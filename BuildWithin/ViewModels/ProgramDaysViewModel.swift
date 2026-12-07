//
//  ProgramDaysViewModel.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import Foundation
import Combine

@MainActor
class ProgramDaysViewModel: ObservableObject {
    @Published var days: [WorkoutDay] = []
    @Published var weeks: [Week] = []
    @Published var program: Program
    @Published var isActive: Bool = false
    
    private let repository: ProgramRepository
    private let progressStore: ProgressStoreProtocol
    private var allPrograms: [ProgramContent] = []
    
    init(program: Program, repository: ProgramRepository, progressStore: ProgressStoreProtocol, allPrograms: [ProgramContent]) {
        self.program = program
        self.repository = repository
        self.progressStore = progressStore
        self.allPrograms = allPrograms
        loadDays()
        checkActiveStatus()
    }
    
    private func loadDays() {
        days = repository.days(for: program.id, in: allPrograms)
    }
    
    func checkActiveStatus() {
        isActive = progressStore.getActiveProgramId() == program.id
    }
    
    func isDayCompleted(_ workoutDay: WorkoutDay) -> Bool {
        return progressStore.getWorkoutDayCompletion(programId: program.id, workoutDayId: workoutDay.id) != nil
    }
    
    func getCompletionDate(for workoutDay: WorkoutDay) -> Date? {
        return progressStore.getWorkoutDayCompletion(programId: program.id, workoutDayId: workoutDay.id)?.completedAt
    }
    
    func startProgram() throws {
        try progressStore.setActiveProgram(programId: program.id)
        isActive = true
    }
    
    func endProgram() throws {
        try progressStore.clearActiveProgram()
        isActive = false
    }
}
