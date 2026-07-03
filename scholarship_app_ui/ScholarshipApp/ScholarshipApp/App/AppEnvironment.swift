import Foundation
import SwiftUI

/// Bag of shared repositories injected once at the root and observed via `@EnvironmentObject`.
@MainActor
final class AppEnvironment: ObservableObject {
    let auth: AuthRepository
    let profiles: ProfileRepository
    let scholarships: ScholarshipRepository
    let essays: EssayRepository
    let attachments: AttachmentRepository

    init() {
        self.auth = AuthRepository.shared
        self.profiles = ProfileRepository()
        self.scholarships = ScholarshipRepository()
        self.essays = EssayRepository()
        self.attachments = AttachmentRepository()
    }
}
