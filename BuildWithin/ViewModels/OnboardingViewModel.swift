//
//  OnboardingViewModel.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import Foundation
import Combine

@MainActor
class OnboardingViewModel: ObservableObject {
    @Published var currentStep: Int = 0
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isComplete: Bool = false
    
    // Phase 1: Foundation (Critical Safety & Constraints)
    @Published var healthConditions: [String] = ["No health concerns"]
    @Published var injuries: [String] = ["No current issues"]
    @Published var goal: String = "General fitness"
    @Published var experienceLevel: String = "Beginner (0-6 months)"
    @Published var age: String = "26-35"
    @Published var height: String = ""
    @Published var weight: String = ""
    @Published var bodyCompositionGoal: String = "Normal"
    @Published var gender: String = "Prefer not to say"
    
    // Phase 2: Program Structure
    @Published var workoutFrequency: Int = 3
    @Published var programDurationWeeks: Int = 4
    @Published var timePerSession: Int = 45
    @Published var equipment: [String] = ["Dumbbells"]
    @Published var trainingLocation: String = "Commercial gym"
    
    // Phase 3: Personalization & Optimization
    @Published var sleepHours: Int = 7
    @Published var sleepQuality: String = "Good"
    @Published var stressLevel: String = "Moderate"
    @Published var nutrition: String = "Good"
    @Published var hydration: String = "Good"
    @Published var splitType: String = "Push/Pull/Legs"
    @Published var restDayPreference: String = "Flexible"
    @Published var focusAreas: [String] = []
    @Published var exercisePreferences: String = "No preference"
    @Published var intensityPreference: String = "Moderate"
    
    // Phase 4: Additional Context
    @Published var mobility: String = "Good"
    @Published var currentActivityLevel: String = "Moderately active (3-5 days/week)"
    @Published var previousProgramExperience: String = "No"
    @Published var benchPress: String = ""
    @Published var squat: String = ""
    @Published var deadlift: String = ""
    
    private let generationService: ProgramGenerationService
    private let saveService: ProgramSaveService
    
    init(generationService: ProgramGenerationService = ProgramGenerationService(),
         saveService: ProgramSaveService = ProgramSaveService()) {
        self.generationService = generationService
        self.saveService = saveService
    }
    
    var totalSteps: Int {
        return 25 // Total number of questions
    }
    
    var progress: Double {
        return Double(currentStep) / Double(totalSteps)
    }
    
    func nextStep() {
        if currentStep < totalSteps - 1 {
            currentStep += 1
        }
    }
    
    func previousStep() {
        if currentStep > 0 {
            currentStep -= 1
        }
    }
    
    func generateProgram() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let userProfile = buildUserProfile()
            let programContent = try await generationService.generateProgram(userProfile: userProfile)
            try saveService.saveProgram(programContent)
            isComplete = true
        } catch {
            errorMessage = error.localizedDescription
            print("Error generating program: \(error)")
        }
        
        isLoading = false
    }
    
    private func buildUserProfile() -> UserProfile {
        var strengthLevels: StrengthLevels? = nil
        if !benchPress.isEmpty || !squat.isEmpty || !deadlift.isEmpty {
            strengthLevels = StrengthLevels(
                benchPress: benchPress.isEmpty ? nil : benchPress,
                squat: squat.isEmpty ? nil : squat,
                deadlift: deadlift.isEmpty ? nil : deadlift
            )
        }
        
        // Map equipment display names to enum values
        var mappedEquipment: [String] = []
        for equipmentName in equipment {
            switch equipmentName.lowercased() {
            case "full gym":
                mappedEquipment.append(contentsOf: ["dumbbell", "machine", "barbell", "bodyweight", "kettlebell"])
            case "dumbbells":
                mappedEquipment.append("dumbbell")
            case "barbell":
                mappedEquipment.append("barbell")
            case "machines":
                mappedEquipment.append("machine")
            case "bodyweight only":
                mappedEquipment.append("bodyweight")
            case "kettlebells":
                mappedEquipment.append("kettlebell")
            default:
                mappedEquipment.append(equipmentName.lowercased())
            }
        }
        
        // Map focus areas to lowercase
        let mappedFocusAreas = focusAreas.map { $0.lowercased() }
        
        return UserProfile(
            goal: goal,
            experienceLevel: experienceLevel,
            workoutFrequency: workoutFrequency,
            timePerSession: timePerSession,
            programDurationWeeks: programDurationWeeks,
            equipment: Array(Set(mappedEquipment)), // Remove duplicates
            trainingLocation: trainingLocation,
            splitType: splitType,
            restDayPreference: restDayPreference,
            age: age,
            height: height,
            weight: weight,
            bodyCompositionGoal: bodyCompositionGoal,
            healthConditions: healthConditions,
            injuries: injuries,
            mobility: mobility,
            sleepHours: sleepHours,
            sleepQuality: sleepQuality,
            stressLevel: stressLevel,
            nutrition: nutrition,
            hydration: hydration,
            gender: gender,
            focusAreas: mappedFocusAreas,
            exercisePreferences: exercisePreferences,
            intensityPreference: intensityPreference,
            currentActivityLevel: currentActivityLevel,
            previousProgramExperience: previousProgramExperience,
            strengthLevels: strengthLevels
        )
    }
}
