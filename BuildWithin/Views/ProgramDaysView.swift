//
//  ProgramDaysView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct ProgramDaysView: View {
    let program: Program
    let repository: ProgramRepository
    let progressStore: ProgressStoreProtocol
    let allPrograms: [ProgramContent]
    
    @StateObject private var viewModel: ProgramDaysViewModel
    @State private var showEndProgramAlert = false
    @State private var showSwitchProgramAlert = false
    @State private var showDeleteAlert = false
    @State private var activeProgramId: String?
    @Environment(\.dismiss) private var dismiss
    
    init(program: Program, repository: ProgramRepository, progressStore: ProgressStoreProtocol, allPrograms: [ProgramContent]) {
        self.program = program
        self.repository = repository
        self.progressStore = progressStore
        self.allPrograms = allPrograms
        _viewModel = StateObject(wrappedValue: ProgramDaysViewModel(
            program: program,
            repository: repository,
            progressStore: progressStore,
            allPrograms: allPrograms
        ))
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
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Enrollment status banner (only show if active)
                        if viewModel.isActive {
                            if repository.isUserGenerated(programId: program.id) {
                                List {
                                    HStack {
                                        HStack(spacing: 8) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(.appPrimaryGreen)
                                                .font(.system(size: 16))
                                            Text("Active Program")
                                                .font(.subheadline)
                                                .fontWeight(.medium)
                                                .foregroundColor(.appTextPrimary)
                                        }
                                        
                                        Spacer()
                                        
                                        Button(action: {
                                            showEndProgramAlert = true
                                        }) {
                                            Text("End Program")
                                                .font(.subheadline)
                                                .foregroundColor(.red)
                                        }
                                    }
                                    .padding()
                                    .listRowBackground(Color.appCardBackground)
                                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 0, trailing: 16))
                                }
                                .frame(height: 60)
                                .scrollDisabled(true)
                                .listStyle(.plain)
                                .background(Color.appBackground)
                                .cornerRadius(12)
                                .padding(.horizontal)
                                .padding(.top, 8)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        showDeleteAlert = true
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            } else {
                                HStack {
                                    HStack(spacing: 8) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.appPrimaryGreen)
                                            .font(.system(size: 16))
                                        Text("Active Program")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                            .foregroundColor(.appTextPrimary)
                                    }
                                    
                                    Spacer()
                                    
                                    Button(action: {
                                        showEndProgramAlert = true
                                    }) {
                                        Text("End Program")
                                            .font(.subheadline)
                                            .foregroundColor(.red)
                                    }
                                }
                                .padding()
                                .background(Color.appCardBackground)
                                .cornerRadius(12)
                                .padding(.horizontal)
                                .padding(.top, 8)
                            }
                        }
                        
                        if let description = program.description, !description.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(description)
                                    .font(.body)
                                    .foregroundColor(.appTextSecondary)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal)
                            }
                            .padding(.top, 8)
                            .padding(.bottom, 16)
                        }
                        
                        
                        ForEach(viewModel.days) { day in
                            if day.isRestDay {
                                // Rest days are not tappable
                                DayRow(
                                    workoutDay: day,
                                    isCompleted: viewModel.isDayCompleted(day),
                                    isToday: viewModel.isActive ? isToday(day) : false
                                )
                            } else {
                                // Workout days are tappable
                                NavigationLink(destination: WorkoutDayDetailView(
                                    workoutDay: day,
                                    program: program,
                                    repository: repository,
                                    progressStore: progressStore,
                                    allPrograms: allPrograms
                                )) {
                                    DayRow(
                                        workoutDay: day,
                                        isCompleted: viewModel.isDayCompleted(day),
                                        isToday: viewModel.isActive ? isToday(day) : false
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 20)
                }
                
                // Start Program button fixed at bottom
                if !viewModel.isActive {
                    Button(action: {
                        handleStartProgram()
                    }) {
                        HStack {
                            Image(systemName: "play.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 16))
                            Text("Start Program")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.appPrimaryGreen)
                        .cornerRadius(12)
                    }
                    .padding()
                }
            }
        }
        .navigationTitle(program.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if repository.isUserGenerated(programId: program.id) {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showDeleteAlert = true
                    }) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                }
            }
        }
        .onAppear {
            loadActiveProgram()
            viewModel.checkActiveStatus()
        }
        .alert("End Program?", isPresented: $showEndProgramAlert) {
            Button("Cancel", role: .cancel) {}
            Button("End Program", role: .destructive) {
                do {
                    try viewModel.endProgram()
                    activeProgramId = nil
                } catch {
                    print("Error ending program: \(error)")
                }
            }
        } message: {
            Text("Are you sure you want to end this program? You can start it again later, and all your progress will be saved.")
        }
        .alert("Switch Program?", isPresented: $showSwitchProgramAlert) {
            Button("Cancel", role: .cancel) {}
            Button("End & Start") {
                switchProgram()
            }
        } message: {
            Text("You have an active program: \(activeProgramName). End it to start \(program.title)?")
        }
        .alert("Delete Program?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteProgram()
            }
        } message: {
            Text("Are you sure you want to delete \"\(program.title)\"? This action cannot be undone. All progress for this program will be preserved.")
        }
    }
    
    private func loadActiveProgram() {
        activeProgramId = progressStore.getActiveProgramId()
    }
    
    private func handleStartProgram() {
        if let activeId = activeProgramId, activeId != program.id {
            // Another program is active, show switch alert
            showSwitchProgramAlert = true
        } else {
            // No active program or same program, start directly
            do {
                try viewModel.startProgram()
                activeProgramId = program.id
            } catch {
                print("Error starting program: \(error)")
            }
        }
    }
    
    private func switchProgram() {
        do {
            try progressStore.clearActiveProgram()
            try progressStore.setActiveProgram(programId: program.id)
            activeProgramId = program.id
            viewModel.checkActiveStatus()
        } catch {
            print("Error switching program: \(error)")
        }
    }
    
    private func deleteProgram() {
        do {
            // If this program is active, clear it first
            if let activeId = activeProgramId, activeId == program.id {
                try progressStore.clearActiveProgram()
            }
            
            // Delete the program
            try repository.deleteProgram(programId: program.id)
            
            // Navigate back
            dismiss()
        } catch {
            print("Error deleting program: \(error)")
        }
    }
    
    private func isToday(_ workoutDay: WorkoutDay) -> Bool {
        // Rest days should never be marked as "today"
        if workoutDay.isRestDay {
            return false
        }
        
        let activeDays = viewModel.days.filter { !$0.isRestDay }
        
        // 1. If there are any incomplete days, the first one is "today"
        if let firstIncomplete = activeDays.first(where: { !viewModel.isDayCompleted($0) }) {
            return firstIncomplete.id == workoutDay.id
        }
        
        // 2. All days are completed (at least once).
        // We need to find the "edge" where the current round ends.
        // Identify this by finding the first day that was completed *after* the next day.
        // e.g., Day 1 (Jan 5) > Day 2 (Jan 1). Next is Day 2.
        
        for i in 0..<(activeDays.count - 1) {
            let currentDay = activeDays[i]
            let nextDay = activeDays[i+1]
            
            if let date1 = viewModel.getCompletionDate(for: currentDay),
               let date2 = viewModel.getCompletionDate(for: nextDay) {
                if date1 > date2 {
                    return nextDay.id == workoutDay.id
                }
            }
        }
        
        // 3. If dates are all in order (D1 < D2 < D3), it means we just finished a full round (or the last day).
        // The next day is the first day.
        if let firstDay = activeDays.first {
            return firstDay.id == workoutDay.id
        }
        
        return false
    }
}

#Preview {
    NavigationStack {
        ProgramDaysView(
            program: Program(
                id: "prog1",
                title: "5k Runner Prep",
                subtitle: "Running",
                description: "asdfasdfasdfasdfasdf",
                category: .running,
                coverImageURL: "",
                totalDays: 6,
                isActive: true
            ),
            repository: ProgramRepository(),
            progressStore: ProgressStore(),
            allPrograms: []
        )
    }
}
