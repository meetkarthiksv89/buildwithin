//
//  VoiceInputButton.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct VoiceInputButton: View {
    @StateObject private var audioService = AudioRecordingService()
    private let whisperService = WhisperService()
    
    let onTranscriptionComplete: (String, [ParsedSetInfo]) -> Void
    let onError: (String) -> Void
    
    @State private var isRecording = false
    @State private var isProcessing = false
    @State private var showRecordingOverlay = false
    
    var body: some View {
        Button(action: {
            handleButtonTap()
        }) {
            ZStack {
                Circle()
                    .fill(isRecording ? Color.red.opacity(0.2) : Color.appCardBackground)
                    .frame(width: 35, height: 35)
                    .overlay {
                        Circle()
                            .stroke(isRecording ? Color.red : Color.appTextSecondary, lineWidth: isRecording ? 2 : 1)
                    }
                
                if isProcessing {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(.appPrimaryGreen)
                } else {
                    Image(systemName: isRecording ? "mic.fill" : "mic")
                        .foregroundColor(isRecording ? .red : .appTextSecondary)
                        .font(.system(size: 16))
                }
            }
        }
        .disabled(isProcessing)
        .onChange(of: audioService.recordingState) { oldState, newState in
            handleRecordingStateChange(newState)
        }
        .sheet(isPresented: $showRecordingOverlay) {
            RecordingOverlayView(
                isRecording: $isRecording,
                onStop: {
                    stopRecording()
                },
                onCancel: {
                    cancelRecording()
                }
            )
        }
    }
    
    private func handleButtonTap() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        Task {
            do {
                try await audioService.startRecording()
                isRecording = true
                showRecordingOverlay = true
            } catch {
                if let recordingError = error as? RecordingError {
                    onError(recordingError.localizedDescription)
                } else {
                    onError("Failed to start recording: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func stopRecording() {
        guard let audioData = audioService.stopRecording() else {
            onError("Failed to capture audio")
            return
        }
        
        isRecording = false
        isProcessing = true
        showRecordingOverlay = false
        
        Task {
            do {
                let transcription = try await whisperService.transcribe(audioData: audioData)
                let parsedSets = SetInfoParser.parse(transcription)
                
                await MainActor.run {
                    isProcessing = false
                    
                    if parsedSets.isEmpty {
                        onError("Could not parse set information from: \"\(transcription)\"")
                    } else {
                        onTranscriptionComplete(transcription, parsedSets)
                    }
                }
            } catch {
                await MainActor.run {
                    isProcessing = false
                    if let whisperError = error as? WhisperError {
                        onError(whisperError.localizedDescription)
                    } else {
                        onError("Transcription failed: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
    
    private func cancelRecording() {
        audioService.cancelRecording()
        isRecording = false
        showRecordingOverlay = false
    }
    
    private func handleRecordingStateChange(_ state: RecordingState) {
        switch state {
        case .idle:
            isRecording = false
            isProcessing = false
        case .recording:
            isRecording = true
            isProcessing = false
        case .processing:
            isProcessing = true
            isRecording = false
        case .error(let message):
            isRecording = false
            isProcessing = false
            showRecordingOverlay = false
            onError(message)
        }
    }
}

struct RecordingOverlayView: View {
    @Binding var isRecording: Bool
    let onStop: () -> Void
    let onCancel: () -> Void
    
    @State private var pulseScale: CGFloat = 1.0
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Recording indicator
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.3))
                        .frame(width: 120, height: 120)
                        .scaleEffect(pulseScale)
                    
                    Circle()
                        .fill(Color.red)
                        .frame(width: 80, height: 80)
                        .overlay {
                            Image(systemName: "mic.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 40))
                        }
                }
                
                Text("Recording...")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                
                Text("Speak your set information")
                    .font(.body)
                    .foregroundColor(.white.opacity(0.7))
                
                HStack(spacing: 24) {
                    // Cancel button
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.appCardBackground)
                            .cornerRadius(8)
                    }
                    
                    // Stop button
                    Button(action: onStop) {
                        Text("Stop")
                            .font(.headline)
                            .foregroundColor(.black)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.appPrimaryGreen)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                pulseScale = 1.2
            }
        }
    }
}

#Preview {
    VoiceInputButton(
        onTranscriptionComplete: { transcription, sets in
            print("Transcription: \(transcription)")
            print("Parsed sets: \(sets)")
        },
        onError: { error in
            print("Error: \(error)")
        }
    )
    .padding()
    .background(Color.appBackground)
}
