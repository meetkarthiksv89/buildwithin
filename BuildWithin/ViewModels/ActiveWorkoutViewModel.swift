//
//  ActiveWorkoutViewModel.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import Foundation
import Combine

@MainActor
class ActiveWorkoutViewModel: ObservableObject {
    @Published var currentExerciseIndex: Int = 0
    @Published var exercises: [Exercise]
    @Published var setLogs: [String: ExerciseSetLog] = [:]
    @Published var workoutStartTime: Date = Date()
    
    private let progressStore: ProgressStoreProtocol
    private let programId: String
    private let workoutDayId: String
    private var workoutSessionId: UUID?
    
    var currentExercise: Exercise? {
        guard currentExerciseIndex >= 0 && currentExerciseIndex < exercises.count else {
            return nil
        }
        return exercises[currentExerciseIndex]
    }
    
    var canGoToPrevious: Bool {
        return currentExerciseIndex > 0
    }
    
    var canGoToNext: Bool {
        return currentExerciseIndex < exercises.count - 1
    }
    
    var isLastExercise: Bool {
        return currentExerciseIndex == exercises.count - 1
    }
    
    var sessionId: UUID? {
        return workoutSessionId
    }
    
    init(exercises: [Exercise], programId: String, workoutDayId: String, progressStore: ProgressStoreProtocol) {
        self.exercises = exercises
        self.programId = programId
        self.workoutDayId = workoutDayId
        self.progressStore = progressStore
        
        // Create workout session
        do {
            let session = try progressStore.createWorkoutSession(programId: programId, workoutDayId: workoutDayId)
            workoutSessionId = session.id
            workoutStartTime = session.startTime
            
            // Load previous values for each exercise
            loadPreviousWorkoutValues()
        } catch {
            print("Error creating workout session: \(error)")
        }
    }
    
    private func loadPreviousWorkoutValues() {
        // For each exercise, get the most recent set log and pre-populate values
        for exercise in exercises {
            // Try to get the most recent log for this exercise
            if let mostRecentLog = progressStore.getMostRecentSetLog(exerciseId: exercise.id, programId: programId) {
                // Pre-populate all sets of this exercise with the previous values
                // This gives users a starting point based on their last performance
                for set in exercise.sets {
                    // Check if we already have a log for this specific setId (from current session)
                    if setLogs[set.id] == nil {
                        let previousLog = ExerciseSetLog(
                            exerciseId: exercise.id,
                            setId: set.id,
                            setNumber: set.setNumber,
                            completedReps: mostRecentLog.completedReps,
                            completedWeight: mostRecentLog.completedWeight,
                            isCompleted: false // Don't mark as completed, just pre-populate values
                        )
                        setLogs[set.id] = previousLog
                    }
                }
            }
        }
    }
    
    private func getSetNumber(setId: String, exerciseId: String) -> Int? {
        if let exercise = exercises.first(where: { $0.id == exerciseId }),
           let set = exercise.sets.first(where: { $0.id == setId }) {
            return set.setNumber
        }
        return nil
    }
    
    func toggleSetCompletion(setId: String, exerciseId: String) {
        if var existingLog = setLogs[setId] {
            existingLog.isCompleted.toggle()
            if existingLog.setNumber == nil {
                existingLog.setNumber = getSetNumber(setId: setId, exerciseId: exerciseId)
            }
            setLogs[setId] = existingLog
        } else {
            // Create new log
            let newLog = ExerciseSetLog(
                exerciseId: exerciseId,
                setId: setId,
                setNumber: getSetNumber(setId: setId, exerciseId: exerciseId),
                completedReps: nil,
                completedWeight: nil,
                isCompleted: true
            )
            setLogs[setId] = newLog
        }
        
        // Save immediately
        if let log = setLogs[setId] {
            try? progressStore.saveSetLog(programId: programId, log: log, workoutSessionId: workoutSessionId)
        }
    }
    
    func updateSetReps(setId: String, exerciseId: String, reps: Int?) {
        if var existingLog = setLogs[setId] {
            existingLog.completedReps = reps
            if existingLog.setNumber == nil {
                existingLog.setNumber = getSetNumber(setId: setId, exerciseId: exerciseId)
            }
            setLogs[setId] = existingLog
        } else {
            let newLog = ExerciseSetLog(
                exerciseId: exerciseId,
                setId: setId,
                setNumber: getSetNumber(setId: setId, exerciseId: exerciseId),
                completedReps: reps,
                completedWeight: nil,
                isCompleted: false
            )
            setLogs[setId] = newLog
        }
        
        if let log = setLogs[setId] {
            try? progressStore.saveSetLog(programId: programId, log: log, workoutSessionId: workoutSessionId)
        }
    }
    
    func updateSetWeight(setId: String, exerciseId: String, weight: Double?) {
        if var existingLog = setLogs[setId] {
            existingLog.completedWeight = weight
            if existingLog.setNumber == nil {
                existingLog.setNumber = getSetNumber(setId: setId, exerciseId: exerciseId)
            }
            setLogs[setId] = existingLog
        } else {
            let newLog = ExerciseSetLog(
                exerciseId: exerciseId,
                setId: setId,
                setNumber: getSetNumber(setId: setId, exerciseId: exerciseId),
                completedReps: nil,
                completedWeight: weight,
                isCompleted: false
            )
            setLogs[setId] = newLog
        }
        
        if let log = setLogs[setId] {
            try? progressStore.saveSetLog(programId: programId, log: log, workoutSessionId: workoutSessionId)
        }
    }
    
    func isSetCompleted(setId: String) -> Bool {
        return setLogs[setId]?.isCompleted ?? false
    }
    
    func getSetLog(setId: String) -> ExerciseSetLog? {
        return setLogs[setId]
    }
    
    func nextExercise() {
        guard canGoToNext else { return }
        currentExerciseIndex += 1
    }
    
    func previousExercise() {
        guard canGoToPrevious else { return }
        currentExerciseIndex -= 1
    }
    
    func addSetToCurrentExercise() {
        guard let currentExercise = currentExercise else { return }
        
        // Calculate next set number
        let nextSetNumber: Int
        if let lastSet = currentExercise.sets.last {
            nextSetNumber = lastSet.setNumber + 1
        } else {
            nextSetNumber = 1
        }
        
        // Copy targetReps and targetWeight from last set, or use nil if no sets exist
        let targetReps = currentExercise.sets.last?.targetReps
        let targetWeight = currentExercise.sets.last?.targetWeight
        
        // Create new set with unique ID
        let newSet = ExerciseSet(
            id: UUID().uuidString,
            setNumber: nextSetNumber,
            targetReps: targetReps,
            targetWeight: targetWeight
        )
        
        // Create new exercise with updated sets array
        let updatedExercise = Exercise(
            id: currentExercise.id,
            workoutDayId: currentExercise.workoutDayId,
            name: currentExercise.name,
            order: currentExercise.order,
            equipment: currentExercise.equipment,
            restSeconds: currentExercise.restSeconds,
            targetMuscleGroups: currentExercise.targetMuscleGroups,
            sets: currentExercise.sets + [newSet],
            videoLink: currentExercise.videoLink
        )
        
        // Replace exercise in array
        exercises[currentExerciseIndex] = updatedExercise
    }
    
    func deleteSet(setId: String, exerciseId: String) {
        // Find the exercise index
        guard let exerciseIndex = exercises.firstIndex(where: { $0.id == exerciseId }) else {
            return
        }
        
        let exercise = exercises[exerciseIndex]
        
        // Don't allow deletion if it's the only set remaining
        guard exercise.sets.count > 1 else {
            return
        }
        
        // Remove the set with matching setId
        let updatedSets = exercise.sets.filter { $0.id != setId }
        
        // Renumber remaining sets sequentially (1, 2, 3...)
        let renumberedSets = updatedSets.enumerated().map { index, set in
            ExerciseSet(
                id: set.id,
                setNumber: index + 1,
                targetReps: set.targetReps,
                targetWeight: set.targetWeight
            )
        }
        
        // Create updated exercise with renumbered sets
        let updatedExercise = Exercise(
            id: exercise.id,
            workoutDayId: exercise.workoutDayId,
            name: exercise.name,
            order: exercise.order,
            equipment: exercise.equipment,
            restSeconds: exercise.restSeconds,
            targetMuscleGroups: exercise.targetMuscleGroups,
            sets: renumberedSets,
            videoLink: exercise.videoLink
        )
        
        // Update the exercise in the array
        exercises[exerciseIndex] = updatedExercise
        
        // Clean up set log for deleted set
        setLogs.removeValue(forKey: setId)
    }
    
    func deleteLastSetFromCurrentExercise() {
        guard let currentExercise = currentExercise else { return }
        
        // Don't allow deletion if it's the only set remaining
        guard currentExercise.sets.count > 1 else {
            return
        }
        
        // Get the last set's ID
        guard let lastSet = currentExercise.sets.last else {
            return
        }
        
        // Use the existing deleteSet method
        deleteSet(setId: lastSet.id, exerciseId: currentExercise.id)
    }
    
    var canDeleteLastSet: Bool {
        guard let currentExercise = currentExercise else { return false }
        return currentExercise.sets.count > 1
    }
    
    func fillSetsFromVoiceInput(parsedSets: [ParsedSetInfo]) {
        guard let currentExercise = currentExercise else { return }
        
        // Create a dictionary mapping set numbers to parsed info
        var setInfoMap: [Int: ParsedSetInfo] = [:]
        for parsedSet in parsedSets {
            setInfoMap[parsedSet.setNumber] = parsedSet
        }
        
        // Update each set in the current exercise
        for set in currentExercise.sets {
            if let parsedInfo = setInfoMap[set.setNumber] {
                // Update reps if provided
                if let reps = parsedInfo.reps {
                    updateSetReps(setId: set.id, exerciseId: currentExercise.id, reps: reps)
                }
                
                // Update weight if provided
                if let weight = parsedInfo.weight {
                    updateSetWeight(setId: set.id, exerciseId: currentExercise.id, weight: weight)
                }
            }
        }
    }
    
    func finishWorkout() throws {
        guard let sessionId = workoutSessionId else {
            throw NSError(domain: "ActiveWorkoutViewModel", code: 1, userInfo: [NSLocalizedDescriptionKey: "No workout session found"])
        }
        
        // Finish the workout session
        try progressStore.finishWorkout(programId: programId, workoutSessionId: sessionId)
        
        // Also save completion for backward compatibility
        let completion = WorkoutDayCompletion(
            workoutDayId: workoutDayId,
            completedAt: Date()
        )
        try progressStore.saveWorkoutDayCompletion(programId: programId, completion: completion)
    }
}
