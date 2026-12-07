//
//  ProgramsListViewModel.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import Foundation
import Combine

@MainActor
class ProgramsListViewModel: ObservableObject {
    @Published var programs: [ProgramContent] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var activeProgramId: String?
    
    let repository: ProgramRepository
    private let progressStore: ProgressStoreProtocol?
    
    init(repository: ProgramRepository, progressStore: ProgressStoreProtocol? = nil) {
        self.repository = repository
        self.progressStore = progressStore
    }
    
    func loadPrograms() async {
        isLoading = true
        errorMessage = nil
        
        do {
            programs = try await repository.loadPrograms()
            print("Successfully loaded \(programs.count) programs")
            
            // Load active program ID
            if let progressStore = progressStore {
                activeProgramId = progressStore.getActiveProgramId()
            }
        } catch {
            let errorDesc = error.localizedDescription
            errorMessage = errorDesc
            print("Error loading programs: \(error)")
            print("Error details: \(error)")
        }
        
        isLoading = false
    }
    
    func refreshActiveProgram() {
        if let progressStore = progressStore {
            activeProgramId = progressStore.getActiveProgramId()
        }
    }
}
