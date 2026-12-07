# OpenAI API Key Setup Instructions

## Option 1: iOS Keychain (Recommended for Production) 🔒

**This is the most secure method for production apps.** The API key is stored encrypted in iOS Keychain, protected by the device's Secure Enclave.

### How to Use:

1. **Build and run the app**
2. **Navigate to Settings** (gear icon in the tab bar)
3. **Enter your OpenAI API key** in the text field
4. **Tap "Save Key"**
5. **Done!** Your key is now securely stored

### Security Features:

- ✅ Encrypted storage using iOS Keychain
- ✅ Protected by Secure Enclave (hardware encryption)
- ✅ Not accessible to other apps
- ✅ Not included in device backups
- ✅ Can be deleted anytime from Settings

### Getting Your OpenAI API Key:

1. Go to https://platform.openai.com/api-keys
2. Sign in or create an account
3. Click "Create new secret key"
4. Copy the key (it starts with `sk-`)
5. Paste it in the Settings screen

---

## Option 2: Environment Variable (For Development)

This is convenient for development but **not recommended for production**:

1. **Open Xcode**
2. **Go to Product → Scheme → Edit Scheme...** (or press `⌘<`)
3. **Select "Run"** in the left sidebar
4. **Go to the "Arguments" tab**
5. **Under "Environment Variables"**, click the **+** button
6. **Add:**
   - **Name:** `OPENAI_API_KEY`
   - **Value:** `sk-your-actual-api-key-here` (replace with your real OpenAI API key)
7. **Click "Close"**

**Note:** Make sure to check the checkbox next to the environment variable so it's enabled.

---

## Option 3: Info.plist (For Development Only)

If you prefer to add it directly to the project:

1. **Open Xcode**
2. **Select your project** in the navigator (top item)
3. **Select the "BuildWithin" target**
4. **Go to the "Build Settings" tab**
5. **Search for "Info.plist"** in the search bar
6. **Find "Info.plist Values"** section
7. **Add a new key:**
   - **Key:** `OPENAI_API_KEY`
   - **Value:** `sk-your-actual-api-key-here`

**⚠️ Security Warning:** Don't commit your API key to git! Add it to `.gitignore` or use environment variables.

---

## How Services Access the API Key

All services (`WhisperService`, `RecipeService`, `ProgramGenerationService`) check for the API key in this order:

1. **Direct parameter** (if passed to initializer)
2. **iOS Keychain** (most secure - recommended for production)
3. **Environment variable** (for development)
4. **Info.plist** (for development)

This means you can use Keychain for production while still supporting environment variables for development.

---

## Testing

After setting up the API key:

- **If using Keychain:** Open Settings in the app and verify the key is saved (you'll see a green checkmark)
- **If using environment variable:** Double-check that:
  - The environment variable name is exactly `OPENAI_API_KEY` (case-sensitive)
  - The checkbox next to it is enabled in the scheme settings
  - You've rebuilt the app after adding it

When you tap the mic button or use AI features, they should work. If you see an error about missing API key, verify your setup method above.
