import SwiftUI
import AuthenticationServices

struct AuthView: View {
    @StateObject private var viewModel = AuthViewModel()
    @FocusState private var focusedField: Field?

    enum Field { case email, password }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image("Scholarship_App_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .padding(.top, 32)

                Text(viewModel.mode == .signIn ? "Welcome back" : "Create your account")
                    .font(.title2.bold())

                Picker("", selection: $viewModel.mode) {
                    Text("Sign In").tag(AuthViewModel.Mode.signIn)
                    Text("Sign Up").tag(AuthViewModel.Mode.signUp)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                VStack(spacing: 12) {
                    TextField("Email", text: $viewModel.email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .password }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(10)

                    SecureField("Password", text: $viewModel.password)
                        .textContentType(viewModel.mode == .signIn ? .password : .newPassword)
                        .focused($focusedField, equals: .password)
                        .submitLabel(.go)
                        .onSubmit { Task { await viewModel.submit() } }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(10)
                }
                .padding(.horizontal)

                if let message = viewModel.errorMessage {
                    Text(message).foregroundColor(.red).font(.callout).padding(.horizontal)
                }
                if let info = viewModel.infoMessage {
                    Text(info).foregroundColor(.green).font(.callout).padding(.horizontal)
                }

                Button {
                    Task { await viewModel.submit() }
                } label: {
                    HStack {
                        if viewModel.isBusy { ProgressView().tint(.white) }
                        Text(viewModel.mode == .signIn ? "Sign In" : "Sign Up")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(viewModel.isBusy)
                .padding(.horizontal)

                if viewModel.mode == .signIn {
                    Button("Forgot password?") {
                        Task { await viewModel.sendReset() }
                    }
                    .font(.footnote)
                }

                HStack {
                    Rectangle().frame(height: 1).foregroundColor(.gray.opacity(0.3))
                    Text("or").font(.caption).foregroundColor(.gray)
                    Rectangle().frame(height: 1).foregroundColor(.gray.opacity(0.3))
                }
                .padding(.horizontal)

                SignInWithAppleButton(
                    viewModel.mode == .signIn ? .signIn : .signUp,
                    onRequest: viewModel.prepareAppleRequest,
                    onCompletion: { result in
                        Task { await viewModel.handleAppleResult(result) }
                    }
                )
                .signInWithAppleButtonStyle(.black)
                .frame(height: 50)
                .cornerRadius(12)
                .padding(.horizontal)

                Spacer(minLength: 40)
            }
        }
        .background(Color(.systemBackground).ignoresSafeArea())
    }
}

#Preview {
    AuthView()
}
