//
//  ProgramSaveService.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import Foundation

class ProgramSaveService {
    private let documentsURL: URL
    
    init() {
        guard let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Could not access Documents directory")
        }
        self.documentsURL = documentsURL
    }
    
    func saveProgram(_ programContent: ProgramContent) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        
        let jsonData = try encoder.encode(programContent)
        
        // Create Programs directory in Documents if it doesn't exist
        let programsURL = documentsURL.appendingPathComponent("Programs")
        try FileManager.default.createDirectory(at: programsURL, withIntermediateDirectories: true)
        
        // Save program file
        let fileName = "\(programContent.program.id).json"
        let fileURL = programsURL.appendingPathComponent(fileName)
        try jsonData.write(to: fileURL)
        
        // Update index
        try updateProgramIndex(with: fileName)
    }
    
    private func updateProgramIndex(with fileName: String) throws {
        let indexURL = documentsURL.appendingPathComponent("Programs").appendingPathComponent("program_index.json")
        
        var index: ProgramIndex
        
        // Load existing index if it exists
        if FileManager.default.fileExists(atPath: indexURL.path),
           let indexData = try? Data(contentsOf: indexURL),
           let existingIndex = try? JSONDecoder().decode(ProgramIndex.self, from: indexData) {
            index = existingIndex
        } else {
            // Create new index
            index = ProgramIndex(programFiles: [])
        }
        
        // Add new file if not already present
        if !index.programFiles.contains(fileName) {
            var updatedFiles = index.programFiles
            updatedFiles.append(fileName)
            index = ProgramIndex(programFiles: updatedFiles)
        }
        
        // Save updated index
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        let indexData = try encoder.encode(index)
        try indexData.write(to: indexURL)
    }
    
    func getProgramsDirectory() -> URL {
        return documentsURL.appendingPathComponent("Programs")
    }
}
