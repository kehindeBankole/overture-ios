import AuthenticationServices
import SwiftUI

/// Email log in, plus Apple and Google, plus "Create account".
/// On a cold launch it plays the wordmark handoff: the wordmark moves from the
/// centre to its slot (`motion.gentle`), then content fades up with a short stagger.
struct WelcomeScreen: View {
    @Environment(OnboardingModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var brand
    @FocusState private var focusedField: Field?
    @State private var isSettled: Bool
    /// Visible scroll height, so the action stack sits at the bottom on tall screens
    /// but the content can still scroll on small ones.
    @State private var viewportHeight: CGFloat = 0

    private enum Field { case email, password }

    init(playIntro: Bool) {
        _isSettled = State(initialValue: !playIntro)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                fields
                    .padding(.top, Metrics.space24)
                    .fadeUp(isVisible: isSettled, index: 1, baseDelay: introDelay)
                ErrorFooter(message: inlineError)
                    .padding(.horizontal, Metrics.marginSide)
                    .padding(.top, Metrics.space8)
                Button {
                    focusedField = nil
                    model.path.append(.forgotPassword)
                } label: {
                    Text("Forgot password?")
                        .font(.subheadline)
                        // 44 pt hit area inside the label, so the whole row is tappable.
                        .frame(minHeight: Metrics.minHit)
                        .contentShape(.rect)
                }
                .tint(Palette.accent)
                .padding(.horizontal, Metrics.marginSide)

                Spacer(minLength: Metrics.space32)

                actions
                    .fadeUp(isVisible: isSettled, index: 2, baseDelay: introDelay)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space24)
            .padding(.bottom, Metrics.space8)
            .frame(minHeight: viewportHeight, alignment: .top)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
        .scrollBounceBehavior(.basedOnSize)
        .dismissesKeyboard { focusedField = nil }
        .background(Palette.background)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .animation(Motion.quick, value: inlineError)
        .shakeOnError(trigger: model.errorCount)
        .overlay {
            if !isSettled {
                wordmark
                    .matchedGeometryEffect(id: "wordmark", in: brand)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            guard !isSettled else { return }
            withAnimation(Motion.reduced(Motion.gentle, reduceMotion)) { isSettled = true }
        }
    }

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: Metrics.space16) {
            ZStack(alignment: .leading) {
                if isSettled {
                    wordmark.matchedGeometryEffect(id: "wordmark", in: brand)
                }
            }
            .frame(height: 56, alignment: .leading)

            OnboardingHeader(
                title: "Meet someone worth knowing.",
                subtitle: "Log in, or create an account. Your profile comes next."
            )
            .fadeUp(isVisible: isSettled, index: 0, baseDelay: introDelay)
        }
    }

    private var fields: some View {
        @Bindable var model = model
        return InsetGroup {
            TextField("Email", text: $model.email)
                .textContentType(.username)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focusedField, equals: .email)
                .onSubmit { focusedField = .password }
            PasswordField(placeholder: "Password", text: $model.password, focus: $focusedField, field: .password)
                .submitLabel(.go)
                .onSubmit(logIn)
        }
        .foregroundStyle(Palette.labelPrimary)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            PrimaryButton(title: "Log in", isLoading: model.isSaving, action: logIn)
                .disabled(!model.canLogIn)
                .animation(Motion.quick, value: model.canLogIn)
            OrDivider()
            appleButton
            GoogleSignInButton {
                Task { await model.continueWithGoogle() }
            }
            LegalFootnote()
            SecondaryButton(title: "Create account") {
                focusedField = nil
                model.path.append(.firstName)
            }
        }
        .disabled(model.isSaving)
    }

    // TODO(capability): real Apple sign-in needs a signing team in Xcode plus the
    // Sign in with Apple capability. Without it the system returns an error, which we show.
    private var appleButton: some View {
        SignInWithAppleButton(.continue) { request in
            request.requestedScopes = [.email]
        } onCompletion: { result in
            switch result {
            case .success(let authorization):
                guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                      let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) })
                else {
                    model.appleSignInFailed()
                    return
                }
                Task { await model.continueWithApple(identityToken: token) }
            case .failure(let error):
                if (error as? ASAuthorizationError)?.code == .canceled { return }
                model.appleSignInFailed()
            }
        }
        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
        .frame(height: Metrics.buttonHeight)
        .clipShape(.capsule)
    }

    private var wordmark: some View {
        Text(AppBrand.name)
            .font(.editorialTitle)
            .foregroundStyle(Palette.accent)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Helpers

    private var inlineError: String? {
        model.emailError ?? model.passwordError ?? model.errorMessage ?? model.sessionNotice
    }

    /// Content waits until the wordmark has mostly settled.
    private var introDelay: Double { reduceMotion ? 0 : 0.25 }

    private func logIn() {
        guard model.canLogIn else { return }
        // Release focus first so a later swipe back doesn't raise the keyboard mid-transition.
        focusedField = nil
        Task { await model.logIn() }
    }
}
