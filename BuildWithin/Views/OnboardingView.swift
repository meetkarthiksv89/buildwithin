//
//  OnboardingView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import SwiftUI

struct OnboardingView: View {
    @StateObject private var viewModel: OnboardingViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var navigationState: NavigationState
    
    init() {
        _viewModel = StateObject(wrappedValue: OnboardingViewModel())
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Progress bar
                    ProgressView(value: viewModel.progress)
                        .tint(.appPrimaryGreen)
                        .padding(.horizontal)
                        .padding(.top)
                    
                    // Content
                    ScrollView {
                        VStack(spacing: 24) {
                            if viewModel.isComplete {
                                completionView
                            } else if viewModel.isLoading {
                                loadingView
                            } else {
                                questionView
                            }
                        }
                        .padding()
                    }
                    
                    // Navigation buttons
                    if !viewModel.isComplete && !viewModel.isLoading {
                        HStack(spacing: 16) {
                            if viewModel.currentStep > 0 {
                                Button(action: {
                                    viewModel.previousStep()
                                }) {
                                    Text("Back")
                                        .font(.headline)
                                        .foregroundColor(.appTextPrimary)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.appCardBackground)
                                        .cornerRadius(12)
                                }
                            }
                            
                            Button(action: {
                                if viewModel.currentStep < viewModel.totalSteps - 1 {
                                    viewModel.nextStep()
                                } else {
                                    Task {
                                        await viewModel.generateProgram()
                                    }
                                }
                            }) {
                                Text(viewModel.currentStep < viewModel.totalSteps - 1 ? "Next" : "Generate Program")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.appPrimaryGreen)
                                    .cornerRadius(12)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Create Your Program")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.appTextSecondary)
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private var questionView: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Question \(viewModel.currentStep + 1) of \(viewModel.totalSteps)")
                .font(.caption)
                .foregroundColor(.appTextSecondary)
            
            Group {
                switch viewModel.currentStep {
                case 0: healthConditionsQuestion
                case 1: injuriesQuestion
                case 2: goalQuestion
                case 3: experienceLevelQuestion
                case 4: ageQuestion
                case 5: heightWeightQuestion
                case 6: bodyCompositionQuestion
                case 7: genderQuestion
                case 8: workoutFrequencyQuestion
                case 9: programDurationQuestion
                case 10: timePerSessionQuestion
                case 11: equipmentQuestion
                case 12: trainingLocationQuestion
                case 13: sleepQuestion
                case 14: stressQuestion
                case 15: nutritionHydrationQuestion
                case 16: splitTypeQuestion
                case 17: restDayPreferenceQuestion
                case 18: focusAreasQuestion
                case 19: exercisePreferencesQuestion
                case 20: intensityPreferenceQuestion
                case 21: currentActivityLevelQuestion
                case 22: previousProgramExperienceQuestion
                case 23: strengthLevelsQuestion
                case 24: mobilityQuestion
                default:
                    EmptyView()
                }
            }
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(.appPrimaryGreen)
                .scaleEffect(1.5)
            Text("Generating your personalized program...")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            Text("This may take a moment")
                .font(.subheadline)
                .foregroundColor(.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    private var completionView: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.appPrimaryGreen)
            
            Text("Program Created!")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.appTextPrimary)
            
            Text("Your personalized workout program has been generated and saved.")
                .font(.subheadline)
                .foregroundColor(.appTextSecondary)
                .multilineTextAlignment(.center)
            
            Button(action: {
                navigationState.popToRoot()
                dismiss()
            }) {
                Text("View Programs")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.appPrimaryGreen)
                    .cornerRadius(12)
            }
            .padding(.top)
        }
        .padding()
    }
    
    // MARK: - Questions
    
    private var healthConditionsQuestion: some View {
        QuestionView(
            title: "Do you have any health conditions or take medications that affect your ability to exercise?",
            options: ["No health concerns", "Cardiovascular conditions", "Joint/musculoskeletal issues", "Metabolic conditions", "Other"],
            selection: Binding(
                get: { viewModel.healthConditions.first ?? "" },
                set: { viewModel.healthConditions = $0.isEmpty ? [] : [$0] }
            )
        )
    }
    
    private var injuriesQuestion: some View {
        QuestionView(
            title: "Do you have any current injuries, pain, or physical limitations?",
            options: ["No current issues", "Upper body (shoulder, elbow, wrist, neck)", "Lower body (knee, ankle, hip, back)", "Core/spine issues", "Mobility restrictions"],
            selection: Binding(
                get: { viewModel.injuries.first ?? "" },
                set: { viewModel.injuries = $0.isEmpty ? [] : [$0] }
            )
        )
    }
    
    private var goalQuestion: some View {
        QuestionView(
            title: "What is your primary fitness goal?",
            options: ["Fat loss", "Muscle gain", "Strength building", "General fitness", "Athletic performance"],
            selection: $viewModel.goal
        )
    }
    
    private var experienceLevelQuestion: some View {
        QuestionView(
            title: "What's your current fitness experience level?",
            options: ["Beginner (0-6 months)", "Intermediate (6 months - 2 years)", "Advanced (2+ years)"],
            selection: $viewModel.experienceLevel
        )
    }
    
    private var ageQuestion: some View {
        QuestionView(
            title: "What is your age?",
            options: ["Under 18", "18-25", "26-35", "36-45", "46-55", "56-65", "65+"],
            selection: $viewModel.age
        )
    }
    
    private var heightWeightQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What are your current height and weight?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            TextField("Height (e.g., 5'10\" or 178 cm)", text: $viewModel.height)
                .textFieldStyle(OnboardingTextFieldStyle())
            
            TextField("Weight (e.g., 180 lbs or 82 kg)", text: $viewModel.weight)
                .textFieldStyle(OnboardingTextFieldStyle())
        }
    }
    
    private var bodyCompositionQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What is your current body composition and goal?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            Picker("Current", selection: Binding(
                get: { viewModel.bodyCompositionGoal },
                set: { viewModel.bodyCompositionGoal = $0 }
            )) {
                Text("Underweight").tag("Underweight")
                Text("Normal").tag("Normal")
                Text("Overweight").tag("Overweight")
                Text("Obese").tag("Obese")
            }
            .pickerStyle(.menu)
            .tint(.appPrimaryGreen)
        }
    }
    
    private var genderQuestion: some View {
        QuestionView(
            title: "What is your gender?",
            options: ["Male", "Female", "Prefer not to say"],
            selection: $viewModel.gender
        )
    }
    
    private var workoutFrequencyQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How many days per week can you commit to working out?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            Picker("Days per week", selection: $viewModel.workoutFrequency) {
                Text("3 days").tag(3)
                Text("4 days").tag(4)
                Text("5 days").tag(5)
                Text("6 days").tag(6)
            }
            .pickerStyle(.segmented)
            .tint(.appPrimaryGreen)
        }
    }
    
    private var programDurationQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How long would you like this program to run?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            Picker("Duration", selection: $viewModel.programDurationWeeks) {
                Text("2 weeks").tag(2)
                Text("4 weeks").tag(4)
                Text("6 weeks").tag(6)
                Text("8 weeks").tag(8)
                Text("12 weeks").tag(12)
            }
            .pickerStyle(.menu)
            .tint(.appPrimaryGreen)
        }
    }
    
    private var timePerSessionQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How much time can you dedicate per workout session?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            Picker("Time", selection: $viewModel.timePerSession) {
                Text("30 minutes").tag(30)
                Text("45 minutes").tag(45)
                Text("60 minutes").tag(60)
                Text("75+ minutes").tag(75)
            }
            .pickerStyle(.segmented)
            .tint(.appPrimaryGreen)
        }
    }
    
    private var equipmentQuestion: some View {
        MultiSelectQuestionView(
            title: "What equipment do you have access to?",
            options: ["Full gym", "Dumbbells", "Barbell", "Machines", "Bodyweight only", "Kettlebells"],
            selections: $viewModel.equipment
        )
    }
    
    private var trainingLocationQuestion: some View {
        QuestionView(
            title: "Where do you prefer to train?",
            options: ["Commercial gym", "Home gym", "Outdoor", "Mixed"],
            selection: $viewModel.trainingLocation
        )
    }
    
    private var sleepQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How many hours of sleep do you typically get per night?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            Picker("Hours", selection: $viewModel.sleepHours) {
                Text("Less than 5").tag(4)
                Text("5-6").tag(6)
                Text("7-8").tag(8)
                Text("9+").tag(9)
            }
            .pickerStyle(.segmented)
            .tint(.appPrimaryGreen)
            
            Text("How would you rate your sleep quality?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
                .padding(.top)
            
            QuestionView(
                title: "",
                options: ["Poor", "Fair", "Good", "Excellent"],
                selection: $viewModel.sleepQuality
            )
        }
    }
    
    private var stressQuestion: some View {
        QuestionView(
            title: "How would you describe your current stress levels?",
            options: ["Very low", "Low", "Moderate", "High", "Very high"],
            selection: $viewModel.stressLevel
        )
    }
    
    private var nutritionHydrationQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How would you rate your current nutrition and hydration habits?")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            QuestionView(
                title: "Nutrition",
                options: ["Poor", "Fair", "Good", "Excellent"],
                selection: $viewModel.nutrition
            )
            
            QuestionView(
                title: "Hydration",
                options: ["Poor", "Fair", "Good", "Excellent"],
                selection: $viewModel.hydration
            )
        }
    }
    
    private var splitTypeQuestion: some View {
        QuestionView(
            title: "What type of workout split do you prefer?",
            options: ["Push/Pull/Legs", "Upper/Lower", "Full Body", "Body Part Split"],
            selection: $viewModel.splitType
        )
    }
    
    private var restDayPreferenceQuestion: some View {
        QuestionView(
            title: "How do you prefer rest days distributed?",
            options: ["After each workout day", "Clustered (e.g., weekends)", "Flexible"],
            selection: $viewModel.restDayPreference
        )
    }
    
    private var focusAreasQuestion: some View {
        MultiSelectQuestionView(
            title: "Are there specific muscle groups you want to prioritize?",
            options: ["Chest", "Back", "Shoulders", "Arms", "Legs", "Core"],
            selections: $viewModel.focusAreas
        )
    }
    
    private var exercisePreferencesQuestion: some View {
        QuestionView(
            title: "Do you have any exercise preferences?",
            options: ["Prefer compound movements", "Prefer isolation exercises", "No preference"],
            selection: Binding(
                get: { viewModel.exercisePreferences.isEmpty ? "No preference" : viewModel.exercisePreferences },
                set: { viewModel.exercisePreferences = $0 }
            )
        )
    }
    
    private var intensityPreferenceQuestion: some View {
        QuestionView(
            title: "What intensity level are you comfortable with?",
            options: ["Low (longer rest, lighter weights)", "Moderate", "High (shorter rest, heavier weights)"],
            selection: $viewModel.intensityPreference
        )
    }
    
    private var currentActivityLevelQuestion: some View {
        QuestionView(
            title: "How active are you currently?",
            options: ["Sedentary", "Lightly active (1-3 days/week)", "Moderately active (3-5 days/week)", "Very active (6-7 days/week)"],
            selection: $viewModel.currentActivityLevel
        )
    }
    
    private var previousProgramExperienceQuestion: some View {
        QuestionView(
            title: "Have you followed structured workout programs before?",
            options: ["Yes", "No"],
            selection: $viewModel.previousProgramExperience
        )
    }
    
    private var strengthLevelsQuestion: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What are your current or past strength levels for key exercises? (Optional)")
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            TextField("Bench Press (e.g., 185 lbs x 5)", text: $viewModel.benchPress)
                .textFieldStyle(OnboardingTextFieldStyle())
            
            TextField("Squat (e.g., 225 lbs x 5)", text: $viewModel.squat)
                .textFieldStyle(OnboardingTextFieldStyle())
            
            TextField("Deadlift (e.g., 275 lbs x 5)", text: $viewModel.deadlift)
                .textFieldStyle(OnboardingTextFieldStyle())
        }
    }
    
    private var mobilityQuestion: some View {
        QuestionView(
            title: "How would you rate your current mobility and flexibility?",
            options: ["Poor", "Fair", "Good", "Excellent"],
            selection: $viewModel.mobility
        )
    }
}

// MARK: - Supporting Views

struct QuestionView: View {
    let title: String
    let options: [String]
    @Binding var selection: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.appTextPrimary)
            }
            
            VStack(spacing: 12) {
                ForEach(options, id: \.self) { option in
                    Button(action: {
                        selection = option
                    }) {
                        HStack {
                            Text(option)
                                .font(.body)
                                .foregroundColor(.appTextPrimary)
                            
                            Spacer()
                            
                            if selection == option {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.appPrimaryGreen)
                            } else {
                                Image(systemName: "circle")
                                    .foregroundColor(.appTextSecondary)
                            }
                        }
                        .padding()
                        .background(Color.appCardBackground)
                        .cornerRadius(12)
                    }
                }
            }
        }
    }
}

struct MultiSelectQuestionView: View {
    let title: String
    let options: [String]
    @Binding var selections: [String]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)
                .foregroundColor(.appTextPrimary)
            
            VStack(spacing: 12) {
                ForEach(options, id: \.self) { option in
                    Button(action: {
                        if selections.contains(option) {
                            selections.removeAll { $0 == option }
                        } else {
                            selections.append(option)
                        }
                    }) {
                        HStack {
                            Text(option)
                                .font(.body)
                                .foregroundColor(.appTextPrimary)
                            
                            Spacer()
                            
                            if selections.contains(option) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.appPrimaryGreen)
                            } else {
                                Image(systemName: "circle")
                                    .foregroundColor(.appTextSecondary)
                            }
                        }
                        .padding()
                        .background(Color.appCardBackground)
                        .cornerRadius(12)
                    }
                }
            }
        }
    }
}

struct OnboardingTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding()
            .background(Color.appCardBackground)
            .foregroundColor(.appTextPrimary)
            .cornerRadius(12)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(NavigationState())
}
