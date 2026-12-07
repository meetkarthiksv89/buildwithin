//  ProgramsListView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct ProgramsListView: View {
    @StateObject private var viewModel: ProgramsListViewModel
    @EnvironmentObject var navigationState: NavigationState
    @State private var showOnboarding = false
    let progressStore: ProgressStoreProtocol
    
    init(repository: ProgramRepository, progressStore: ProgressStoreProtocol) {
        _viewModel = StateObject(wrappedValue: ProgramsListViewModel(repository: repository, progressStore: progressStore))
        self.progressStore = progressStore
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(.appPrimaryGreen)
                        Text("Loading programs...")
                            .foregroundColor(.appTextSecondary)
                    }
                } else if let errorMessage = viewModel.errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.appTextSecondary)
                        Text("Error loading programs")
                            .font(.headline)
                            .foregroundColor(.appTextPrimary)
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundColor(.appTextSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else {
                    VStack(spacing: 0) {
                        // Header
                        HStack {
                            Text("Training")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.appTextPrimary)
                            
                            Spacer()
                            
                            HStack(spacing: 12) {
                                NavigationLink(destination: WorkoutHistoryView(
                                    progressStore: progressStore,
                                    allPrograms: viewModel.programs
                                )) {
                                    Circle()
                                        .fill(Color.appCardBackground)
                                        .frame(width: 40, height: 40)
                                        .overlay {
                                            Image(systemName: "clock.fill")
                                                .foregroundColor(.appTextSecondary)
                                                .font(.system(size: 16))
                                        }
                                }
                                
                                Button(action: {
                                    showOnboarding = true
                                }) {
                                    Circle()
                                        .fill(Color.appPrimaryGreen)
                                        .frame(width: 40, height: 40)
                                        .overlay {
                                            Image(systemName: "plus")
                                                .foregroundColor(.white)
                                                .font(.system(size: 16, weight: .bold))
                                        }
                                }
                            }
                        }
                        .padding()
                        
                        // Programs list
                        ScrollView {
                            VStack(spacing: 24) {
                                // In Progress section
                                let activePrograms = viewModel.programs.filter { $0.program.id == viewModel.activeProgramId }
                                if !activePrograms.isEmpty {
                                    VStack(alignment: .leading, spacing: 16) {
                                        Text("In Progress")
                                            .font(.headline)
                                            .foregroundColor(.appTextPrimary)
                                            .padding(.horizontal)
                                        
                                        ForEach(activePrograms) { programContent in
                                            NavigationLink(destination: ProgramDaysView(
                                                program: programContent.program,
                                                repository: viewModel.repository,
                                                progressStore: progressStore,
                                                allPrograms: viewModel.programs
                                            )) {
                                                ProgramCard(
                                                    program: programContent.program,
                                                    isActive: true
                                                )
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                            .padding(.horizontal)
                                        }
                                    }
                                }
                                
                                // Others section
                                let otherPrograms = viewModel.programs.filter { $0.program.id != viewModel.activeProgramId }
                                if !otherPrograms.isEmpty {
                                    VStack(alignment: .leading, spacing: 16) {
                                        // Only show "Others" header if there are active programs
                                        if !activePrograms.isEmpty {
                                            Text("Others")
                                                .font(.headline)
                                                .foregroundColor(.appTextPrimary)
                                                .padding(.horizontal)
                                        }
                                        
                                        ForEach(otherPrograms) { programContent in
                                            NavigationLink(destination: ProgramDaysView(
                                                program: programContent.program,
                                                repository: viewModel.repository,
                                                progressStore: progressStore,
                                                allPrograms: viewModel.programs
                                            )) {
                                                ProgramCard(
                                                    program: programContent.program,
                                                    isActive: false
                                                )
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                            .padding(.horizontal)
                                        }
                                    }
                                }
                            }
                            .padding(.vertical)
                        }
                    }
                }
            }
            .task {
                await viewModel.loadPrograms()
            }
            .onAppear {
                viewModel.refreshActiveProgram()
                Task {
                    await viewModel.loadPrograms()
                }
            }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView()
            }
        }
        .id(navigationState.stackId)
    }
}

#Preview {
    ProgramsListView(repository: ProgramRepository(), progressStore: ProgressStore())
        .environmentObject(NavigationState())
}
