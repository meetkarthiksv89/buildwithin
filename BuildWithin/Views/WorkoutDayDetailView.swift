//
//  WorkoutDayDetailView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct WorkoutDayDetailView: View {
    let workoutDay: WorkoutDay
    let program: Program
    let repository: ProgramRepository
    let progressStore: ProgressStoreProtocol
    let allPrograms: [ProgramContent]
    
    @StateObject private var viewModel: WorkoutDayDetailViewModel
    @State private var showActiveWorkout = false
    @State private var activeProgramId: String?
    @State private var showEnrollmentAlert = false
    @State private var showSwitchProgramAlert = false
    
    init(workoutDay: WorkoutDay, program: Program, repository: ProgramRepository, progressStore: ProgressStoreProtocol, allPrograms: [ProgramContent]) {
        self.workoutDay = workoutDay
        self.program = program
        self.repository = repository
        self.progressStore = progressStore
        self.allPrograms = allPrograms
        _viewModel = StateObject(wrappedValue: WorkoutDayDetailViewModel(
            workoutDay: workoutDay,
            repository: repository,
            progressStore: progressStore,
            allPrograms: allPrograms
        ))
    }
    
    private var isProgramEnrolled: Bool {
        activeProgramId == program.id
    }
    
    private var activeProgramName: String {
        guard let activeId = activeProgramId,
              let activeProgram = allPrograms.first(where: { $0.program.id == activeId }) else {
            return "Unknown Program"
        }
        return activeProgram.program.title
    }
    
    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header section
                        VStack(alignment: .leading, spacing: 12) {
                            Text(workoutDay.title)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.appTextPrimary)
                            
                            if let description = workoutDay.description {
                                Text(description)
                                    .font(.body)
                                    .foregroundColor(.appTextSecondary)
                            }
                            
                            // Duration and difficulty
                            HStack(spacing: 16) {
                                HStack(spacing: 4) {
                                    Image(systemName: "clock.fill")
                                        .foregroundColor(.appPrimaryGreen)
                                        .font(.system(size: 14))
                                    Text("\(workoutDay.estimatedDurationMinutes) mins")
                                        .foregroundColor(.appTextPrimary)
                                }
                                
                                Rectangle()
                                    .fill(Color.appTextSecondary.opacity(0.3))
                                    .frame(width: 1, height: 16)
                                
                                HStack(spacing: 4) {
                                    Image(systemName: "chart.bar.fill")
                                        .foregroundColor(.appPrimaryGreen)
                                        .font(.system(size: 14))
                                    Text("Intermediate")
                                        .foregroundColor(.appTextPrimary)
                                }
                            }
                            .font(.subheadline)
                        }
                        .padding()
                        
                        Divider()
                            .background(Color.appTextSecondary.opacity(0.3))
                            .padding(.horizontal)
                        
                        // Routine section
                        HStack {
                            Text("ROUTINE")
                                .font(.caption)
                                .foregroundColor(.appTextSecondary)
                            
                            Spacer()
                            
                            Text("\(viewModel.exercises.count) Exercises")
                                .font(.caption)
                                .foregroundColor(.appTextSecondary)
                        }
                        .padding(.horizontal)
                        
                        // Exercise list
                        ForEach(viewModel.exercises) { exercise in
                            ExerciseRow(exercise: exercise)
                                .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
                
                // Start Workout button
                Button(action: {
                    handleStartWorkout()
                }) {
                    HStack {
                        Image(systemName: "play.fill")
                            .foregroundColor(.black)
                            .font(.system(size: 16))
                        Text("Start Workout")
                            .font(.headline)
                            .foregroundColor(.black)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isProgramEnrolled || activeProgramId == nil ? Color.appPrimaryGreen : Color.gray)
                    .cornerRadius(12)
                }
                .padding()
                .disabled(!isProgramEnrolled && activeProgramId != nil)
            }
        }
        .navigationTitle("DAY \(String(format: "%02d", workoutDay.dayNumber))")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            loadActiveProgram()
        }
        .fullScreenCover(isPresented: $showActiveWorkout) {
            ActiveWorkoutView(
                exercises: viewModel.exercises,
                programId: program.id,
                workoutDayId: workoutDay.id,
                programName: program.title,
                workoutDayName: workoutDay.title,
                allPrograms: allPrograms,
                progressStore: progressStore
            )
        }
        .alert("Start Program?", isPresented: $showEnrollmentAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Start Program") {
                enrollAndStartWorkout()
            }
        } message: {
            Text("Start \(program.title)? This will be your active training program.")
        }
        .alert("Switch Program?", isPresented: $showSwitchProgramAlert) {
            Button("Cancel", role: .cancel) {}
            Button("End & Start") {
                switchProgramAndStartWorkout()
            }
        } message: {
            Text("You have an active program: \(activeProgramName). End it to start \(program.title)?")
        }
    }
    
    private func loadActiveProgram() {
        activeProgramId = progressStore.getActiveProgramId()
    }
    
    private func handleStartWorkout() {
        if isProgramEnrolled {
            // Program is enrolled, start workout directly
            showActiveWorkout = true
        } else if activeProgramId == nil {
            // No active program, show enrollment alert
            showEnrollmentAlert = true
        } else {
            // Different program is active, show switch alert
            showSwitchProgramAlert = true
        }
    }
    
    private func enrollAndStartWorkout() {
        do {
            try progressStore.setActiveProgram(programId: program.id)
            activeProgramId = program.id
            showActiveWorkout = true
        } catch {
            print("Error enrolling program: \(error)")
        }
    }
    
    private func switchProgramAndStartWorkout() {
        do {
            try progressStore.clearActiveProgram()
            try progressStore.setActiveProgram(programId: program.id)
            activeProgramId = program.id
            showActiveWorkout = true
        } catch {
            print("Error switching program: \(error)")
        }
    }
}

#Preview {
    NavigationStack {
        WorkoutDayDetailView(
            workoutDay: WorkoutDay(
                id: "day1",
                programId: "prog1",
                dayNumber: 14,
                title: "Upper Body Power",
                description: "Focus on building strength in the chest, shoulders, and triceps with compound movements. Keep rest times strictly under 90 seconds.",
                estimatedDurationMinutes: 45,
                isRestDay: false
            ),
            program: Program(
                id: "prog1",
                title: "Test Program",
                subtitle: "Test",
                description: nil,
                category: .strength,
                coverImageURL: "",
                totalDays: 4,
                isActive: true
            ),
            repository: ProgramRepository(),
            progressStore: ProgressStore(),
            allPrograms: []
        )
    }
}
