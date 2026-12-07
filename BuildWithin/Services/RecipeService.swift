//
//  RecipeService.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import Foundation

class RecipeService {
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1/chat/completions"
    private let model = "gpt-3.5-turbo"
    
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
    
    func generateRecipe(from mealDetail: MealDetail) async throws -> Recipe {
        guard !apiKey.isEmpty else {
            throw RecipeError.missingAPIKey
        }
        
        // Build the prompt
        let prompt = buildPrompt(from: mealDetail)
        
        // Create request body with JSON response format
        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                [
                    "role": "user",
                    "content": prompt
                ]
            ],
            "temperature": 0.7,
            "max_tokens": 1500,
            "response_format": [
                "type": "json_object"
            ]
        ]
        
        guard let url = URL(string: baseURL) else {
            throw RecipeError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            throw RecipeError.invalidRequest
        }
        
        request.httpBody = jsonData
        
        // Perform request
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw RecipeError.networkError(error)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RecipeError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            // Try to parse error message
            if let errorData = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorData["error"] as? [String: Any],
               let message = errorMessage["message"] as? String {
                throw RecipeError.apiError(message)
            }
            throw RecipeError.apiError("API request failed with status code: \(httpResponse.statusCode)")
        }
        
        // Parse response
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let contentString = message["content"] as? String,
              let contentData = contentString.data(using: .utf8),
              let recipeJson = try? JSONSerialization.jsonObject(with: contentData) as? [String: Any] else {
            throw RecipeError.invalidResponse
        }
        
        // Parse structured recipe JSON
        return try parseRecipe(from: recipeJson)
    }
    
    private func parseRecipe(from json: [String: Any]) throws -> Recipe {
        guard let dishName = json["dishName"] as? String,
              let ingredientsArray = json["ingredients"] as? [[String: Any]],
              let instructionsArray = json["instructions"] as? [String] else {
            throw RecipeError.invalidResponse
        }
        
        let ingredients = try ingredientsArray.map { ingredientDict -> RecipeIngredient in
            guard let name = ingredientDict["name"] as? String,
                  let quantity = ingredientDict["quantity"] as? String else {
                throw RecipeError.invalidResponse
            }
            return RecipeIngredient(name: name, quantity: quantity)
        }
        
        let tips = json["tips"] as? [String]
        
        return Recipe(
            dishName: dishName,
            ingredients: ingredients,
            instructions: instructionsArray,
            tips: tips
        )
    }
    
    private func buildPrompt(from mealDetail: MealDetail) -> String {
        var prompt = "Generate a healthy and tasty recipe for a dish to cook using the following ingredients:\n\n"
        
        // Add ingredients section
        prompt += "Available Ingredients:\n"
        for ingredient in mealDetail.ingredients {
            var ingredientLine = "- \(ingredient.name): \(ingredient.quantity)"
            if let description = ingredient.description {
                ingredientLine += " (\(description))"
            }
            prompt += ingredientLine + "\n"
        }
        
        // Add nutritional information
        prompt += "\nTarget Nutritional Information:\n"
        prompt += "- Calories: \(Int(mealDetail.calories)) kcal\n"
        prompt += "- Carbs: \(Int(mealDetail.macros.carbs))g, Fat: \(Int(mealDetail.macros.fat))g, Protein: \(Int(mealDetail.macros.protein))g\n"
        
        // Add instructions
        prompt += "\nCreate a recipe that:\n"
        prompt += "1. Uses the provided ingredients to make a delicious dish\n"
        prompt += "2. Is healthy and nutritious\n"
        prompt += "3. Is tasty and flavorful\n"
        prompt += "\nRespond with a JSON object in the following format:\n"
        prompt += "{\n"
        prompt += "  \"dishName\": \"Creative and descriptive name for the dish\",\n"
        prompt += "  \"ingredients\": [\n"
        prompt += "    {\"name\": \"Ingredient name\", \"quantity\": \"Amount needed\"},\n"
        prompt += "    ...\n"
        prompt += "  ],\n"
        prompt += "  \"instructions\": [\n"
        prompt += "    \"Step 1: First instruction\",\n"
        prompt += "    \"Step 2: Second instruction\",\n"
        prompt += "    ...\n"
        prompt += "  ],\n"
        prompt += "  \"tips\": [\n"
        prompt += "    \"Optional helpful tip 1\",\n"
        prompt += "    \"Optional helpful tip 2\"\n"
        prompt += "  ]\n"
        prompt += "}\n"
        prompt += "\nInclude all provided ingredients plus any basic cooking ingredients needed (salt, pepper, oil, etc.). Make instructions clear and step-by-step. Tips are optional but recommended."
        
        return prompt
    }
}

enum RecipeError: LocalizedError {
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
