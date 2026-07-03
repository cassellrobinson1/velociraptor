#!/usr/bin/env ruby
# Rewrites the ScholarshipApp Xcode project to match the new folder layout
# and adds the supabase-swift SPM dependency.
#
# Safe to re-run: it removes stale references before adding new ones.

require 'xcodeproj'

PROJECT_PATH = File.expand_path(
  '../scholarship_app_ui/ScholarshipApp/ScholarshipApp.xcodeproj',
  __dir__
)
APP_SOURCE_ROOT = File.expand_path(
  '../scholarship_app_ui/ScholarshipApp/ScholarshipApp',
  __dir__
)

project = Xcodeproj::Project.open(PROJECT_PATH)

app_target = project.targets.find { |t| t.name == 'ScholarshipApp' }
raise 'Cannot find ScholarshipApp target' unless app_target

app_group = project.main_group['ScholarshipApp']
raise 'Cannot find ScholarshipApp group' unless app_group

# --------------------------------------------------------------------
# 1. Remove stale file references we no longer want in the project.
# --------------------------------------------------------------------
stale_file_names = %w[ContentView.swift ViewA.swift ViewB.swift ViewC.swift]

stale_file_names.each do |name|
  refs = project.files.select { |f| f.path && File.basename(f.path) == name }
  refs.each do |ref|
    app_target.source_build_phase.files.each do |bf|
      bf.remove_from_project if bf.file_ref == ref
    end
    ref.remove_from_project
  end
end

# --------------------------------------------------------------------
# 2. Ensure the folder groups exist under ScholarshipApp.
# --------------------------------------------------------------------
NEW_GROUPS = %w[App Auth Onboarding Main Discover Favorites Essays Profile Repositories Services].freeze

NEW_GROUPS.each do |name|
  next if app_group[name]
  group = app_group.new_group(name, name)
  group.set_source_tree('<group>')
end

# Also want to make sure existing groups still resolve
existing_groups = {
  'Components' => app_group['Components'],
  'Models'     => app_group['Models'],
  'Views'      => app_group['Views']
}
existing_groups.each_pair do |name, g|
  next if g
  new_g = app_group.new_group(name, name)
  new_g.set_source_tree('<group>')
  existing_groups[name] = new_g
end

# --------------------------------------------------------------------
# 3. Register every Swift file we expect to exist.
# --------------------------------------------------------------------
# key: group name under ScholarshipApp, value: array of filenames living there
FILE_LAYOUT = {
  'App'          => %w[AppEnvironment.swift RootView.swift],
  'Auth'         => %w[AuthView.swift AuthViewModel.swift],
  'Onboarding'   => %w[OnboardingFlowView.swift OnboardingViewModel.swift],
  'Main'         => %w[MainTabView.swift],
  'Discover'     => %w[DiscoverView.swift DiscoverViewModel.swift ScholarshipDetailView.swift],
  'Favorites'    => %w[FavoritesView.swift FavoritesViewModel.swift],
  'Essays'       => %w[EssaysListView.swift EssayEditorView.swift EssaysViewModel.swift],
  'Profile'      => %w[ProfileView.swift ProfileViewModel.swift],
  'Repositories' => %w[AuthRepository.swift ProfileRepository.swift ScholarshipRepository.swift EssayRepository.swift AttachmentRepository.swift],
  'Services'     => %w[SupabaseClientProvider.swift SecretsProvider.swift PushService.swift AnalyticsService.swift CrashReporting.swift],
  'Components'   => %w[ScholarshipCard.swift BadgeView.swift],
  'Models'       => %w[UserProfile.swift Scholarship.swift ScholarshipCriterion.swift Essay.swift ScholarshipInteraction.swift]
}.freeze

FILE_LAYOUT.each do |group_name, filenames|
  group = app_group[group_name]
  raise "Missing group #{group_name}" unless group

  filenames.each do |filename|
    disk_path = File.join(APP_SOURCE_ROOT, group_name, filename)
    unless File.exist?(disk_path)
      warn "SKIP: #{disk_path} does not exist on disk"
      next
    end

    # Remove any existing reference to this exact filename to avoid duplicates.
    stale = project.files.select do |f|
      f.path && File.basename(f.path) == filename && f.parent == group
    end
    stale.each do |ref|
      app_target.source_build_phase.files.each do |bf|
        bf.remove_from_project if bf.file_ref == ref
      end
      ref.remove_from_project
    end

    file_ref = group.new_reference(filename)
    file_ref.last_known_file_type = 'sourcecode.swift'
    app_target.add_file_references([file_ref])
  end
end

# --------------------------------------------------------------------
# 4. Rewire the top-level ScholarshipApp.swift file reference (path
#    hasn't changed, but confirm it's still referenced).
# --------------------------------------------------------------------
main_ref = project.files.find { |f| f.path == 'ScholarshipApp.swift' }
if main_ref.nil?
  new_main = app_group.new_reference('ScholarshipApp.swift')
  new_main.last_known_file_type = 'sourcecode.swift'
  app_target.add_file_references([new_main])
end

# --------------------------------------------------------------------
# 5. Ensure SplashScreenView.swift under Views is still linked.
# --------------------------------------------------------------------
views_group = app_group['Views']
if views_group
  splash_ref = project.files.find do |f|
    f.path && File.basename(f.path) == 'SplashScreenView.swift'
  end
  if splash_ref.nil?
    ref = views_group.new_reference('SplashScreenView.swift')
    ref.last_known_file_type = 'sourcecode.swift'
    app_target.add_file_references([ref])
  end
end

# --------------------------------------------------------------------
# 6. Add the supabase-swift SPM package + link Supabase product to the app.
# --------------------------------------------------------------------
SUPABASE_REPO = 'https://github.com/supabase/supabase-swift'
SUPABASE_MIN_VERSION = '2.5.1'

existing_ref = project.root_object.package_references.find do |ref|
  ref.repositoryURL == SUPABASE_REPO
end

package_ref =
  if existing_ref
    existing_ref
  else
    ref = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
    ref.repositoryURL = SUPABASE_REPO
    ref.requirement = { 'kind' => 'upToNextMajorVersion', 'minimumVersion' => SUPABASE_MIN_VERSION }
    project.root_object.package_references << ref
    ref
  end

# The main "Supabase" product exposes auth, postgrest, storage, functions, realtime.
existing_product = app_target.package_product_dependencies.find do |d|
  d.product_name == 'Supabase' && d.package == package_ref
end

unless existing_product
  product = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
  product.package = package_ref
  product.product_name = 'Supabase'
  app_target.package_product_dependencies << product

  build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  build_file.product_ref = product
  app_target.frameworks_build_phase.files << build_file
end

# --------------------------------------------------------------------
# 7. Wire the entitlements file + iOS capabilities we need for push +
#    Sign in with Apple. Idempotent: only touches build settings.
# --------------------------------------------------------------------
ENTITLEMENTS_PATH = 'ScholarshipApp/ScholarshipApp.entitlements'

app_target.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = ENTITLEMENTS_PATH
  # Ensure Push + Sign in with Apple show up under Signing & Capabilities.
  system_capabilities = project.root_object.attributes['TargetAttributes'] ||= {}
  target_attrs = system_capabilities[app_target.uuid] ||= {}
  caps = target_attrs['SystemCapabilities'] ||= {}
  caps['com.apple.Push']            = { 'enabled' => 1 }
  caps['com.apple.developer.applesignin'] = { 'enabled' => 1 }
end

# Add the entitlements file to the project group (not compiled, just referenced).
entitlements_ref = project.files.find do |f|
  f.path && File.basename(f.path) == 'ScholarshipApp.entitlements'
end
unless entitlements_ref
  ref = app_group.new_reference('ScholarshipApp.entitlements')
  ref.last_known_file_type = 'text.plist.entitlements'
end

# --------------------------------------------------------------------
# 8. Save.
# --------------------------------------------------------------------
project.save

puts "Wrote Xcode project."
puts "Targets: #{project.targets.map(&:name).join(', ')}"
puts "SPM packages:"
project.root_object.package_references.each do |ref|
  puts "  #{ref.repositoryURL}"
end
puts "App target Swift sources (#{app_target.source_build_phase.files.count} files):"
app_target.source_build_phase.files.each do |bf|
  puts "  #{bf.display_name}"
end
