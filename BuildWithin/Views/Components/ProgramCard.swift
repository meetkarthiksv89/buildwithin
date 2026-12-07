//
//  ProgramCard.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct ProgramCard: View {
    let program: Program
    let isActive: Bool
    
    init(program: Program, isActive: Bool = false) {
        self.program = program
        self.isActive = isActive
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Cover image placeholder
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appCardBackground)
                .frame(width: 80, height: 80)
                .overlay {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .foregroundColor(.appTextSecondary)
                        .font(.system(size: 32))
                }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(program.title)
                        .font(.headline)
                        .foregroundColor(.appTextPrimary)
                    
                    if isActive {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.appPrimaryGreen)
                                .font(.system(size: 14))
                            Text("Active")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.appPrimaryGreen)
                        }
                    }
                }
                
                Text(program.subtitle)
                    .font(.subheadline)
                    .foregroundColor(.appLightGreen)
            }
            
            Spacer()
        }
        .padding()
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.appPrimaryGreen.opacity(isActive ? 0.25 : 0.15),
                    Color.appCardBackground
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isActive ? Color.appPrimaryGreen.opacity(0.5) : Color.appPrimaryGreen.opacity(0.2), lineWidth: isActive ? 2 : 1)
        )
        .cornerRadius(16)
    }
}

#Preview {
    VStack(spacing: 16) {
        ProgramCard(program: Program(
            id: "test",
            title: "Fat Loss 4-Day Split",
            subtitle: "Push • Pull • Legs • Full Body",
            description: nil,
            category: .strength,
            coverImageURL: "",
            totalDays: 4,
            isActive: true
        ), isActive: true)
        
        ProgramCard(program: Program(
            id: "test2",
            title: "Lean Gain Program",
            subtitle: "Strength Training",
            description: nil,
            category: .strength,
            coverImageURL: "",
            totalDays: 4,
            isActive: false
        ), isActive: false)
    }
    .background(Color.appBackground)
    .padding()
}
