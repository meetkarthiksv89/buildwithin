//
//  ProgramRepository.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import Foundation
import Combine

@MainActor
class ProgramRepository: ObservableObject {
    private let bundle: Bundle
    
    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }
    
    func loadPrograms() async throws -> [ProgramContent] {
        var programs: [ProgramContent] = []
        
        // Load from bundle (pre-installed programs)
        if let bundlePrograms = try? await loadBundlePrograms() {
            programs.append(contentsOf: bundlePrograms)
        }
        
        // Load from Documents (user-generated programs)
        if let userPrograms = try? await loadUserPrograms() {
            programs.append(contentsOf: userPrograms)
        }
        
        return programs
    }
    
    private func loadBundlePrograms() async throws -> [ProgramContent] {
        // Try loading with subdirectory first, then without
        var indexURL = bundle.url(forResource: "program_index", withExtension: "json", subdirectory: "Programs")
        if indexURL == nil {
            indexURL = bundle.url(forResource: "program_index", withExtension: "json")
        }
        
        guard let indexURL = indexURL else {
            // List all JSON files in bundle for debugging
            if let resourcePath = bundle.resourcePath {
                print("Available resources: \(try? FileManager.default.contentsOfDirectory(atPath: resourcePath))")
            }
            throw ProgramRepositoryError.indexNotFound
        }
        
        let indexData = try Data(contentsOf: indexURL)
        let index = try JSONDecoder().decode(ProgramIndex.self, from: indexData)
        
        // Load each program file
        var programs: [ProgramContent] = []
        
        for fileName in index.programFiles {
            let baseName = fileName.replacingOccurrences(of: ".json", with: "")
            var programURL = bundle.url(forResource: baseName, withExtension: "json", subdirectory: "Programs")
            
            if programURL == nil {
                programURL = bundle.url(forResource: baseName, withExtension: "json")
            }
            
            guard let programURL = programURL else {
                print("Warning: Could not find program file: \(fileName)")
                continue
            }
            
            let programData = try Data(contentsOf: programURL)
            let program = try JSONDecoder().decode(ProgramContent.self, from: programData)
            programs.append(program)
        }
        
        return programs
    }
    
    private func loadUserPrograms() async throws -> [ProgramContent] {
        guard let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return []
        }
        
        let programsURL = documentsURL.appendingPathComponent("Programs")
        let indexURL = programsURL.appendingPathComponent("program_index.json")
        
        // Check if user programs index exists
        guard FileManager.default.fileExists(atPath: indexURL.path) else {
            return [] // No user programs yet
        }
        
        let indexData = try Data(contentsOf: indexURL)
        let index = try JSONDecoder().decode(ProgramIndex.self, from: indexData)
        
        var programs: [ProgramContent] = []
        for fileName in index.programFiles {
            let programURL = programsURL.appendingPathComponent(fileName)
            
            guard FileManager.default.fileExists(atPath: programURL.path) else {
                continue
            }
            
            let programData = try Data(contentsOf: programURL)
            let program = try JSONDecoder().decode(ProgramContent.self, from: programData)
            programs.append(program)
        }
        
        return programs
    }
    
    func days(for programId: String, in programs: [ProgramContent]) -> [WorkoutDay] {
        guard let program = programs.first(where: { $0.program.id == programId }) else {
            return []
        }
        return program.workoutDays.sorted { $0.dayNumber < $1.dayNumber }
    }
    
    func exercises(for workoutDayId: String, in programs: [ProgramContent]) -> [Exercise] {
        var allExercises: [Exercise] = []
        for program in programs {
            let dayExercises = program.exercises.filter { $0.workoutDayId == workoutDayId }
            allExercises.append(contentsOf: dayExercises)
        }
        return allExercises.sorted { $0.order < $1.order }
    }
    
    func exercises(for workoutDayId: String, programId: String, in programs: [ProgramContent]) -> [Exercise] {
        guard let program = programs.first(where: { $0.program.id == programId }) else {
            return []
        }
        return program.exercises
            .filter { $0.workoutDayId == workoutDayId }
            .sorted { $0.order < $1.order }
    }
    
    func isUserGenerated(programId: String) -> Bool {
        guard let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return false
        }
        
        let programsURL = documentsURL.appendingPathComponent("Programs")
        let fileName = "\(programId).json"
        let fileURL = programsURL.appendingPathComponent(fileName)
        
        return FileManager.default.fileExists(atPath: fileURL.path)
    }
    
    func deleteProgram(programId: String) throws {
        guard let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw ProgramRepositoryError.indexNotFound
        }
        
        let programsURL = documentsURL.appendingPathComponent("Programs")
        let fileName = "\(programId).json"
        let fileURL = programsURL.appendingPathComponent(fileName)
        
        // Check if file exists
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw ProgramRepositoryError.programFileNotFound(fileName)
        }
        
        // Delete the program file
        try FileManager.default.removeItem(at: fileURL)
        
        // Update index
        let indexURL = programsURL.appendingPathComponent("program_index.json")
        
        guard FileManager.default.fileExists(atPath: indexURL.path),
              let indexData = try? Data(contentsOf: indexURL),
              var index = try? JSONDecoder().decode(ProgramIndex.self, from: indexData) else {
            return // Index doesn't exist or is invalid, nothing to update
        }
        
        // Remove file from index
        var updatedFiles = index.programFiles.filter { $0 != fileName }
        index = ProgramIndex(programFiles: updatedFiles)
        
        // Save updated index
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        let updatedIndexData = try encoder.encode(index)
        try updatedIndexData.write(to: indexURL)
    }
}

enum ProgramRepositoryError: LocalizedError {
    case indexNotFound
    case programFileNotFound(String)
    case decodingError(Error)
    
    var errorDescription: String? {
        switch self {
        case .indexNotFound:
            return "Program index file not found"
        case .programFileNotFound(let fileName):
            return "Program file not found: \(fileName)"
        case .decodingError(let error):
            return "Failed to decode program: \(error.localizedDescription)"
        }
    }
}
