# Whisper Voice Input Setup Guide

## OpenAI API Key Configuration

To use the voice input feature, you need to configure your OpenAI API key. You have several options:

### Option 1: Environment Variable (Recommended for Development)
Set the `OPENAI_API_KEY` environment variable in your Xcode scheme:
1. In Xcode, go to Product → Scheme → Edit Scheme
2. Select "Run" in the left sidebar
3. Go to the "Arguments" tab
4. Under "Environment Variables", add:
   - Name: `OPENAI_API_KEY`
   - Value: `your-api-key-here`

### Option 2: Info.plist (For Testing)
Add the key to your Info.plist file:
```xml
<key>OPENAI_API_KEY</key>
<string>your-api-key-here</string>
```

**Note:** This is not secure for production apps. Use Option 1 or Option 3 for production.

### Option 3: Secure Storage (Recommended for Production)
For production apps, consider:
- Using iOS Keychain to store the API key
- Having users input the key in Settings
- Using a backend service to proxy API calls

## Microphone Permission

✅ **Already Configured!** The microphone permission has been added to your Xcode project settings.

The `NSMicrophoneUsageDescription` key has been added to your project's build settings. When you build and run the app, iOS will automatically request microphone permission when the user first taps the mic button.

If you need to modify the permission description:
1. Open your project in Xcode
2. Select your target (BuildWithin)
3. Go to the "Info" tab
4. Find "Privacy - Microphone Usage Description" and edit the text if needed

## Usage

1. Tap the microphone button next to the exercise name
2. Speak your set information in natural language, for example:
   - "Set 1: 10 reps at 135 pounds, set 2: 8 reps at 140 pounds"
   - "10 reps 135 pounds, 8 reps 140 pounds"
   - "First set: 10 reps, 135 pounds. Second set: 8 reps, 140 pounds"
3. Tap "Stop" when finished
4. The app will transcribe and parse your input, then automatically fill in all sets

## Supported Formats

The parser supports various natural language formats:
- Explicit set numbers: "set 1", "set 2", "first set", "second set", etc.
- Sequential format: "10 reps 135, 8 reps 140" (assumes sequential order)
- Weight units: "pounds", "lbs", "kg", "kilograms"
- Rep variations: "reps", "repetitions"

## Troubleshooting

- **"OpenAI API key is missing"**: Make sure you've configured the API key using one of the methods above
- **"Microphone permission denied"**: Go to Settings → BuildWithin → Microphone and enable access
- **Parsing errors**: Try speaking more clearly or using a more structured format
