//
//  RecipeView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import SwiftUI

struct RecipeView: View {
    let mealDetail: MealDetail
    
    @State private var recipe: Recipe?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    
    private let recipeService = RecipeService()
    
    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()
            
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.appPrimaryGreen)
                    Text("Generating recipe...")
                        .font(.headline)
                        .foregroundColor(.appTextSecondary)
                }
            } else if let recipe = recipe {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Dish Name Header
                        VStack(alignment: .leading, spacing: 8) {
                            Text(recipe.dishName)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.appTextPrimary)
                            
                            HStack(spacing: 4) {
                                Image(systemName: "fork.knife")
                                    .font(.caption)
                                    .foregroundColor(.appPrimaryGreen)
                                Text("Generated Recipe")
                                    .font(.subheadline)
                                    .foregroundColor(.appTextSecondary)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top)
                        
                        // Ingredients Section
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Ingredients")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.appTextPrimary)
                                
                                Spacer()
                                
                                Text("\(recipe.ingredients.count) ITEMS")
                                    .font(.caption)
                                    .foregroundColor(.appTextSecondary)
                                    .textCase(.uppercase)
                            }
                            
                            VStack(spacing: 8) {
                                ForEach(recipe.ingredients) { ingredient in
                                    IngredientCard(name: ingredient.name, quantity: ingredient.quantity)
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Instructions Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Instructions")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.appTextPrimary)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(Array(recipe.instructions.enumerated()), id: \.offset) { index, instruction in
                                    InstructionStep(number: index + 1, instruction: instruction)
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Tips Section (if available)
                        if let tips = recipe.tips, !tips.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(spacing: 8) {
                                    Image(systemName: "lightbulb.fill")
                                        .foregroundColor(.appPrimaryGreen)
                                    Text("Cooking Tips")
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundColor(.appTextPrimary)
                                }
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(tips, id: \.self) { tip in
                                        TipCard(tip: tip)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        // Regenerate Button
                        Button(action: {
                            generateRecipe()
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 16, weight: .bold))
                                Text("Regenerate Recipe")
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.appPrimaryGreen)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                        .padding(.bottom)
                    }
                }
            } else if let errorMessage = errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 48))
                        .foregroundColor(.red)
                    
                    Text("Error")
                        .font(.headline)
                        .foregroundColor(.appTextPrimary)
                    
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundColor(.appTextSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Button(action: {
                        generateRecipe()
                    }) {
                        Text("Try Again")
                            .fontWeight(.semibold)
                            .foregroundColor(.black)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.appPrimaryGreen)
                            .cornerRadius(12)
                    }
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if recipe == nil && !isLoading {
                generateRecipe()
            }
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
            }
        }
    }
    
    private func generateRecipe() {
        isLoading = true
        errorMessage = nil
        recipe = nil
        
        Task {
            do {
                let generatedRecipe = try await recipeService.generateRecipe(from: mealDetail)
                await MainActor.run {
                    self.recipe = generatedRecipe
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                    if let recipeError = error as? RecipeError {
                        self.errorMessage = recipeError.localizedDescription
                    } else {
                        self.errorMessage = "Failed to generate recipe: \(error.localizedDescription)"
                    }
                    self.showError = true
                }
            }
        }
    }
}

struct IngredientCard: View {
    let name: String
    let quantity: String
    
    var body: some View {
        HStack {
            Circle()
                .fill(Color.appPrimaryGreen.opacity(0.3))
                .frame(width: 8, height: 8)
            
            Text(name)
                .font(.body)
                .foregroundColor(.appTextPrimary)
            
            Spacer()
            
            Text(quantity)
                .font(.subheadline)
                .foregroundColor(.appTextSecondary)
        }
        .padding(12)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.appPrimaryGreen.opacity(0.1),
                    Color.appCardBackground
                ]),
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.appPrimaryGreen.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(8)
    }
}

struct InstructionStep: View {
    let number: Int
    let instruction: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.appPrimaryGreen)
                    .frame(width: 28, height: 28)
                
                Text("\(number)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.black)
            }
            
            Text(instruction)
                .font(.body)
                .foregroundColor(.appTextPrimary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.appPrimaryGreen.opacity(0.15),
                    Color.appCardBackground
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appPrimaryGreen.opacity(0.3), lineWidth: 1)
        )
        .cornerRadius(12)
    }
}

struct TipCard: View {
    let tip: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "star.fill")
                .font(.caption)
                .foregroundColor(.appPrimaryGreen)
                .padding(.top, 2)
            
            Text(tip)
                .font(.subheadline)
                .foregroundColor(.appTextPrimary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.appPrimaryGreen.opacity(0.1),
                    Color.appCardBackground
                ]),
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.appPrimaryGreen.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(8)
    }
}

#Preview {
    NavigationStack {
        RecipeView(mealDetail: MealDetail(
            meal: Meal(
                id: "test",
                mealType: .breakfast,
                name: "Idli + Whey Protein",
                isDefault: true,
                macros: Macronutrients(carbs: 37, fat: 6, protein: 32),
                calories: 326,
                imageURL: nil
            ),
            ingredients: [
                MealIngredient(
                    id: "1",
                    mealId: "test",
                    name: "Sooji",
                    description: nil,
                    quantity: "40 g",
                    macros: Macronutrients(carbs: 32, fat: 0.7, protein: 5.3),
                    calories: 155
                ),
                MealIngredient(
                    id: "2",
                    mealId: "test",
                    name: "Veggies",
                    description: "Onion, Tomatoes, Green Pepper",
                    quantity: "50 g",
                    macros: Macronutrients(carbs: 4.5, fat: 0, protein: 0),
                    calories: 18
                )
            ]
        ))
    }
}
