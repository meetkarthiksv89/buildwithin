//
//  AudioRecordingService.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import Foundation
import AVFoundation
import Combine

enum RecordingState: Equatable {
    case idle
    case recording
    case processing
    case error(String)
}

@MainActor
class AudioRecordingService: NSObject, ObservableObject {
    @Published var recordingState: RecordingState = .idle
    @Published var hasPermission: Bool = false
    
    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession = AVAudioSession.sharedInstance()
    private var recordingURL: URL?
    
    override init() {
        super.init()
        checkPermission()
    }
    
    func checkPermission() {
        switch audioSession.recordPermission {
        case .granted:
            hasPermission = true
        case .denied, .undetermined:
            hasPermission = false
        @unknown default:
            hasPermission = false
        }
    }
    
    func requestPermission() async -> Bool {
        return await withCheckedContinuation { continuation in
            audioSession.requestRecordPermission { granted in
                Task { @MainActor in
                    self.hasPermission = granted
                    continuation.resume(returning: granted)
                }
            }
        }
    }
    
    func startRecording() async throws {
        if !hasPermission {
            let granted = await requestPermission()
            guard granted else {
                throw RecordingError.permissionDenied
            }
        }
        
        guard recordingState == .idle else {
            throw RecordingError.alreadyRecording
        }
        
        // Configure audio session
        try audioSession.setCategory(.record, mode: .default)
        try audioSession.setActive(true)
        
        // Create recording URL
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        recordingURL = documentsPath.appendingPathComponent("recording_\(UUID().uuidString).m4a")
        
        guard let url = recordingURL else {
            throw RecordingError.couldNotCreateFile
        }
        
        // Audio settings optimized for Whisper API (16kHz, mono)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        // Create recorder
        audioRecorder = try AVAudioRecorder(url: url, settings: settings)
        audioRecorder?.delegate = self
        
        guard let recorder = audioRecorder, recorder.record() else {
            throw RecordingError.couldNotStartRecording
        }
        
        recordingState = .recording
    }
    
    func stopRecording() -> Data? {
        guard recordingState == .recording else {
            return nil
        }
        
        audioRecorder?.stop()
        audioRecorder = nil
        
        // Deactivate audio session
        try? audioSession.setActive(false)
        
        recordingState = .processing
        
        // Read audio file data
        guard let url = recordingURL else {
            recordingState = .error("No recording file found")
            return nil
        }
        
        guard let audioData = try? Data(contentsOf: url) else {
            recordingState = .error("Could not read audio file")
            return nil
        }
        
        // Clean up file
        try? FileManager.default.removeItem(at: url)
        recordingURL = nil
        
        recordingState = .idle
        return audioData
    }
    
    func cancelRecording() {
        guard recordingState == .recording else { return }
        
        audioRecorder?.stop()
        audioRecorder = nil
        
        // Clean up file
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
            recordingURL = nil
        }
        
        try? audioSession.setActive(false)
        recordingState = .idle
    }
}

extension AudioRecordingService: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if !flag {
                recordingState = .error("Recording failed")
            }
        }
    }
    
    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        Task { @MainActor in
            recordingState = .error(error?.localizedDescription ?? "Unknown recording error")
        }
    }
}

enum RecordingError: LocalizedError {
    case permissionDenied
    case alreadyRecording
    case couldNotCreateFile
    case couldNotStartRecording
    
    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone permission denied"
        case .alreadyRecording:
            return "Recording already in progress"
        case .couldNotCreateFile:
            return "Could not create recording file"
        case .couldNotStartRecording:
            return "Could not start recording"
        }
    }
}
