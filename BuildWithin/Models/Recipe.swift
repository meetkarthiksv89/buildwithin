//
//  Recipe.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import Foundation

struct Recipe: Identifiable, Codable {
    let id: String
    let dishName: String
    let ingredients: [RecipeIngredient]
    let instructions: [String]
    let tips: [String]?
    let generatedAt: Date
    
    init(dishName: String, ingredients: [RecipeIngredient], instructions: [String], tips: [String]? = nil) {
        self.id = UUID().uuidString
        self.dishName = dishName
        self.ingredients = ingredients
        self.instructions = instructions
        self.tips = tips
        self.generatedAt = Date()
    }
}

struct RecipeIngredient: Codable, Identifiable {
    let id: String
    let name: String
    let quantity: String
    
    init(name: String, quantity: String) {
        self.id = UUID().uuidString
        self.name = name
        self.quantity = quantity
    }
}
