//
//  ProgramGenerationService.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import Foundation

struct UserProfile: Codable {
    let goal: String
    let experienceLevel: String
    let workoutFrequency: Int
    let timePerSession: Int
    let programDurationWeeks: Int
    let equipment: [String]
    let trainingLocation: String
    let splitType: String
    let restDayPreference: String
    let age: String
    let height: String
    let weight: String
    let bodyCompositionGoal: String
    let healthConditions: [String]
    let injuries: [String]
    let mobility: String
    let sleepHours: Int
    let sleepQuality: String
    let stressLevel: String
    let nutrition: String
    let hydration: String
    let gender: String
    let focusAreas: [String]
    let exercisePreferences: String
    let intensityPreference: String
    let currentActivityLevel: String
    let previousProgramExperience: String
    let strengthLevels: StrengthLevels?
}

struct StrengthLevels: Codable {
    let benchPress: String?
    let squat: String?
    let deadlift: String?
}

class ProgramGenerationService {
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1/chat/completions"
    private let model = "gpt-4o"
    
    init(apiKey: String? = nil) {
        // Try to get API key from various sources (in order of preference)
        if let key = apiKey {
            self.apiKey = key
        } else if let key = KeychainManager.shared.getAPIKey() {
            // First try Keychain (most secure for production)
            self.apiKey = key
        } else if let key = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] {
            // Fallback to environment variable (for development)
            self.apiKey = key
        } else if let key = Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String {
            // Fallback to Info.plist (for development)
            self.apiKey = key
        } else {
            // No API key found
            self.apiKey = ""
        }
    }
    
    func generateProgram(userProfile: UserProfile) async throws -> ProgramContent {
        guard !apiKey.isEmpty else {
            throw ProgramGenerationError.missingAPIKey
        }
        
        // Build the prompt
        let prompt = buildPrompt(from: userProfile)
        
        // Create request body with JSON response format
        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                [
                    "role": "system",
                    "content": "You are an expert fitness trainer and program designer. Generate workout programs in valid JSON format matching the exact schema provided. Always return valid JSON without markdown formatting."
                ],
                [
                    "role": "user",
                    "content": prompt
                ]
            ],
            "temperature": 0.5,
            "max_tokens": 8000,
            "response_format": [
                "type": "json_object"
            ]
        ]
        
        guard let url = URL(string: baseURL) else {
            throw ProgramGenerationError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            throw ProgramGenerationError.invalidRequest
        }
        
        request.httpBody = jsonData
        
        // Perform request
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ProgramGenerationError.networkError(error)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProgramGenerationError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            // Try to parse error message
            if let errorData = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorData["error"] as? [String: Any],
               let message = errorMessage["message"] as? String {
                throw ProgramGenerationError.apiError(message)
            }
            throw ProgramGenerationError.apiError("API request failed with status code: \(httpResponse.statusCode)")
        }
        
        // Parse response
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let contentString = message["content"] as? String,
              let contentData = contentString.data(using: .utf8),
              let programJson = try? JSONSerialization.jsonObject(with: contentData) as? [String: Any] else {
            throw ProgramGenerationError.invalidResponse
        }
        
        // Parse structured program JSON using JSONDecoder
        return try parseProgramContent(from: programJson)
    }
    
    private func parseProgramContent(from json: [String: Any]) throws -> ProgramContent {
        // Convert to Data for JSONDecoder
        guard let jsonData = try? JSONSerialization.data(withJSONObject: json) else {
            throw ProgramGenerationError.invalidResponse
        }
        
        // Use JSONDecoder to parse into ProgramContent (which uses Codable)
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(ProgramContent.self, from: jsonData)
        } catch {
            // Log the error for debugging
            print("JSON Decoding Error: \(error)")
            throw ProgramGenerationError.invalidResponse
        }
    }
    
    private func calculateExerciseCount(for durationMinutes: Int) -> (min: Int, max: Int) {
        // Account for warm-up time (5-10 minutes)
        let availableTime = max(0, durationMinutes - 10)
        
        // Each exercise takes approximately 6-7 minutes (including sets, rest, transitions)
        // Calculation: 3-4 sets × (30-60s execution + 60-90s rest) + 1 min transition
        let minutesPerExercise = 6.5
        
        let calculatedCount = Int(Double(availableTime) / minutesPerExercise)
        
        // Provide ranges based on duration
        switch durationMinutes {
        case 0..<35:
            return (4, 5)
        case 35..<50:
            return (6, 7)
        case 50..<65:
            return (8, 9)
        case 65..<80:
            return (10, 11)
        default:
            return (12, 13)
        }
    }
    
    private func buildPrompt(from profile: UserProfile) -> String {
        var prompt = "You are an expert fitness trainer and program designer. Create a personalized workout program based on the user's profile below.\n\n"
        
        // Add user profile JSON
        prompt += "USER PROFILE:\n"
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let profileData = try encoder.encode(profile)
            if let profileString = String(data: profileData, encoding: .utf8) {
                prompt += profileString + "\n\n"
            }
        } catch {
            // Fallback to manual formatting if encoding fails
            prompt += "Goal: \(profile.goal)\n"
            prompt += "Experience Level: \(profile.experienceLevel)\n"
            prompt += "Workout Frequency: \(profile.workoutFrequency) days/week\n"
            prompt += "Time Per Session: \(profile.timePerSession) minutes\n"
            prompt += "Program Duration: \(profile.programDurationWeeks) weeks\n"
            prompt += "Equipment: \(profile.equipment.joined(separator: ", "))\n"
            prompt += "Gender: \(profile.gender)\n\n"
        }
        
        // Always create a 7-day weekly plan that repeats
        let totalDays = 7
        
        // Add requirements
        prompt += "REQUIREMENTS:\n"
        prompt += "1. Generate a 7-DAY WEEKLY PLAN that the user will repeat for \(profile.programDurationWeeks) week(s)\n"
        prompt += "2. The program should have exactly 7 days (one complete week)\n"
        prompt += "3. Program ID format: \"prog_[goal]_[frequency]day_[unique_id]\" (e.g., \"prog_fatloss_4day_01\")\n"
        prompt += "4. Workout day IDs format: \"day_[type]_[number]\" or \"day_rest_[number]\" (use day_01 through day_07)\n"
        prompt += "5. Exercise IDs format: \"ex_[daytype]_[exercise_name]\" (use underscores, lowercase)\n"
        prompt += "6. Set IDs format: \"ex_[exercise_id]_s[set_number]\"\n"
        prompt += "7. All exercises must use equipment from: \(profile.equipment.joined(separator: ", "))\n"
        if !profile.injuries.isEmpty {
            prompt += "8. Respect injuries/limitations: \(profile.injuries.joined(separator: ", "))\n"
        }
        if !profile.healthConditions.isEmpty {
            prompt += "9. Respect health conditions: \(profile.healthConditions.joined(separator: ", "))\n"
        }
        prompt += "10. Estimated duration per workout: \(profile.timePerSession) minutes\n"
        prompt += "11. User will work out \(profile.workoutFrequency) days per week - distribute these workout days across the 7-day week\n"
        prompt += "12. Rest days should be distributed according to: \(profile.restDayPreference)\n"
        prompt += "13. Split type: \(profile.splitType)\n"
        prompt += "14. Total days in program JSON: 7 (this represents one week that repeats)\n"
        prompt += "15. The program description should mention that this is a weekly plan to be repeated for \(profile.programDurationWeeks) week(s)\n\n"
        
        // Calculate appropriate exercise count based on duration
        let exerciseCount = calculateExerciseCount(for: profile.timePerSession)
        prompt += "EXERCISE COUNT REQUIREMENTS (CRITICAL):\n"
        prompt += "- For a \(profile.timePerSession)-minute workout, include approximately \(exerciseCount.min)-\(exerciseCount.max) exercises\n"
        prompt += "- This accounts for: 5-10 minutes warm-up, ~6-7 minutes per exercise (including sets, rest periods, and transitions)\n"
        prompt += "- Each exercise typically takes: 3-4 sets × (30-60s execution + 60-90s rest) + 1 minute transition = ~6-7 minutes total\n"
        prompt += "- Exercise count guidelines:\n"
        prompt += "  * 30 minutes: 4-5 exercises\n"
        prompt += "  * 45 minutes: 6-7 exercises\n"
        prompt += "  * 60 minutes: 8-9 exercises\n"
        prompt += "  * 75 minutes: 10-11 exercises\n"
        prompt += "  * 90 minutes: 12-13 exercises\n"
        prompt += "- DO NOT create workouts with too few exercises for the duration (e.g., only 3 exercises for 45 minutes is insufficient)\n"
        prompt += "- Ensure the total exercise count matches the duration to provide a complete, time-appropriate workout\n\n"
        
        // Add exercise selection guidelines
        prompt += "EXERCISE SELECTION GUIDELINES:\n"
        prompt += "- For beginners: Focus on compound movements, simpler exercises\n"
        prompt += "- For intermediate: Mix of compound and isolation exercises\n"
        prompt += "- For advanced: Can include complex movements, higher volume\n"
        prompt += "- Rep ranges:\n"
        prompt += "  * Fat loss: 10-15 reps, 60-90s rest\n"
        prompt += "  * Muscle gain: 8-12 reps, 60-90s rest\n"
        prompt += "  * Strength: 4-6 reps, 120-180s rest\n"
        prompt += "- Sets: Typically 3-4 sets per exercise\n"
        prompt += "- Include warm-up considerations in descriptions\n\n"
        
        // Add enum values
        prompt += "TARGET MUSCLE GROUPS (from Enums.swift):\n"
        prompt += "- chest, back, shoulders, arms, legs, core\n\n"
        
        prompt += "EQUIPMENT TYPES (from Enums.swift):\n"
        prompt += "- barbell, dumbbell, machine, bodyweight, kettlebell\n\n"
        
        prompt += "PROGRAM CATEGORIES (from Enums.swift):\n"
        prompt += "- strength, running, mobility, recovery\n\n"
        
        // Add example JSON structure
        prompt += "EXAMPLE JSON STRUCTURE:\n"
        prompt += "{\n"
        prompt += "  \"program\": {\n"
        prompt += "    \"id\": \"prog_\(profile.goal.lowercased().replacingOccurrences(of: " ", with: "_"))_\(profile.workoutFrequency)day_01\",\n"
        prompt += "    \"title\": \"\(profile.goal)\",\n"
        prompt += "    \"subtitle\": \"\(profile.splitType)\",\n"
        prompt += "    \"description\": \"A comprehensive \(profile.goal.lowercased()) program designed as a 7-day weekly plan. Repeat this week for \(profile.programDurationWeeks) week(s).\",\n"
        prompt += "    \"category\": \"strength\",\n"
        prompt += "    \"coverImageURL\": \"\(profile.goal.lowercased().replacingOccurrences(of: " ", with: "_"))_\(profile.workoutFrequency)day_cover.jpg\",\n"
        prompt += "    \"totalDays\": 7,\n"
        prompt += "    \"isActive\": true\n"
        prompt += "  },\n"
        prompt += "  \"workoutDays\": [\n"
        prompt += "    {\n"
        prompt += "      \"id\": \"day_01\",\n"
        prompt += "      \"programId\": \"prog_\(profile.goal.lowercased().replacingOccurrences(of: " ", with: "_"))_\(profile.workoutFrequency)day_01\",\n"
        prompt += "      \"dayNumber\": 1,\n"
        prompt += "      \"title\": \"Day 1\",\n"
        prompt += "      \"description\": \"Workout description based on split type.\",\n"
        prompt += "      \"estimatedDurationMinutes\": \(profile.timePerSession),\n"
        prompt += "      \"isRestDay\": false\n"
        prompt += "    },\n"
        prompt += "    {\n"
        prompt += "      \"id\": \"day_rest_02\",\n"
        prompt += "      \"programId\": \"prog_\(profile.goal.lowercased().replacingOccurrences(of: " ", with: "_"))_\(profile.workoutFrequency)day_01\",\n"
        prompt += "      \"dayNumber\": 2,\n"
        prompt += "      \"title\": \"Rest\",\n"
        prompt += "      \"description\": \"Rest day\",\n"
        prompt += "      \"estimatedDurationMinutes\": 0,\n"
        prompt += "      \"isRestDay\": true\n"
        prompt += "    }\n"
        prompt += "  ],\n"
        prompt += "  \"exercises\": [\n"
        prompt += "    {\n"
        prompt += "      \"id\": \"ex_day01_incline_db_press\",\n"
        prompt += "      \"workoutDayId\": \"day_01\",\n"
        prompt += "      \"name\": \"Incline Dumbbell Press - \(profile.gender == "Male" ? "Men" : profile.gender == "Female" ? "Women" : "Men")\",\n"
        prompt += "      \"order\": 1,\n"
        prompt += "      \"equipment\": \"dumbbell\",\n"
        prompt += "      \"restSeconds\": 75,\n"
        prompt += "      \"targetMuscleGroups\": [\"chest\", \"shoulders\"],\n"
        prompt += "      \"videoLink\": \"https://www.youtube.com/watch?v=PGXDLiwBT1I\",\n"
        prompt += "      \"sets\": [\n"
        prompt += "        {\n"
        prompt += "          \"id\": \"ex_day01_incline_db_press_s1\",\n"
        prompt += "          \"setNumber\": 1,\n"
        prompt += "          \"targetReps\": 10,\n"
        prompt += "          \"targetWeight\": null\n"
        prompt += "        }\n"
        prompt += "      ]\n"
        prompt += "    }\n"
        prompt += "  ]\n"
        prompt += "}\n\n"
        
        // Add critical requirements
        prompt += "CRITICAL REQUIREMENTS:\n"
        prompt += "- Return ONLY valid JSON, no markdown formatting\n"
        prompt += "- Ensure all IDs are unique and follow the naming conventions\n"
        prompt += "- Include appropriate YouTube video links for exercises (use real, relevant links)\n"
        prompt += "- Set targetWeight to null for all sets (user will fill during workout)\n"
        prompt += "- For rest days, set estimatedDurationMinutes to 0\n"
        prompt += "- Ensure dayNumber increments sequentially (1, 2, 3...)\n"
        prompt += "- Exercise order should be logical (compound movements first, isolation later)\n"
        prompt += "- Match estimatedDurationMinutes to actual exercise count and rest times\n"
        prompt += "- CRITICAL: Ensure exercise count is appropriate for the duration (e.g., 45 minutes = 6-7 exercises, NOT 3)\n"
        prompt += "- Each workout must have enough exercises to fill the allocated time appropriately\n"
        prompt += "- Ensure all workoutDayId references in exercises match actual workout day IDs\n"
        prompt += "- All programId references must match the program.id\n"
        prompt += "- Generate exactly 7 days (day_01 through day_07) representing one complete week\n"
        prompt += "- Distribute \(profile.workoutFrequency) workout days across the 7-day week based on split type and rest day preference\n"
        prompt += "- The remaining days should be rest days\n"
        prompt += "- Each day should have dayNumber from 1 to 7 sequentially\n\n"
        
        prompt += "Generate the complete program JSON now:"
        
        return prompt
    }
}

enum ProgramGenerationError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidRequest
    case invalidResponse
    case apiError(String)
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "OpenAI API key is missing. Please set OPENAI_API_KEY in your environment or Info.plist"
        case .invalidURL:
            return "Invalid API URL"
        case .invalidRequest:
            return "Failed to create API request"
        case .invalidResponse:
            return "Invalid response from API"
        case .apiError(let message):
            return "API Error: \(message)"
        case .networkError(let error):
            return "Network Error: \(error.localizedDescription)"
        }
    }
}
