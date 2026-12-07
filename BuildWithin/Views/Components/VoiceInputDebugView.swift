//
//  VoiceInputDebugView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct VoiceInputDebugView: View {
    let transcription: String
    let parsedSets: [ParsedSetInfo]
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Text("Voice Input Debug")
                    .font(.headline)
                    .foregroundColor(.appTextPrimary)
                
                Spacer()
                
                Button(action: {
                    isPresented = false
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.appTextSecondary)
                        .font(.system(size: 20))
                }
            }
            
            Divider()
                .background(Color.appInactiveGray)
            
            // Transcription Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Transcription (from Whisper API)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.appTextSecondary)
                
                Text(transcription)
                    .font(.body)
                    .foregroundColor(.appTextPrimary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.appCardBackground)
                    .cornerRadius(8)
            }
            
            // Parsed Sets Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Parsed Sets")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.appTextSecondary)
                
                if parsedSets.isEmpty {
                    Text("No sets parsed")
                        .font(.body)
                        .foregroundColor(.red)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.appCardBackground)
                        .cornerRadius(8)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(parsedSets.indices, id: \.self) { index in
                            let set = parsedSets[index]
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Set \(set.setNumber)")
                                        .font(.body)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.appTextPrimary)
                                    
                                    HStack(spacing: 16) {
                                        if let reps = set.reps {
                                            Text("Reps: \(reps)")
                                                .font(.caption)
                                                .foregroundColor(.appTextSecondary)
                                        } else {
                                            Text("Reps: nil")
                                                .font(.caption)
                                                .foregroundColor(.appInactiveGray)
                                        }
                                        
                                        if let weight = set.weight {
                                            Text("Weight: \(String(format: "%.1f", weight))")
                                                .font(.caption)
                                                .foregroundColor(.appTextSecondary)
                                        } else {
                                            Text("Weight: nil")
                                                .font(.caption)
                                                .foregroundColor(.appInactiveGray)
                                        }
                                    }
                                }
                                
                                Spacer()
                            }
                            .padding(12)
                            .background(Color.appCardBackground)
                            .cornerRadius(8)
                        }
                    }
                }
            }
            
            // JSON representation (for advanced debugging)
            VStack(alignment: .leading, spacing: 8) {
                Text("JSON Representation")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.appTextSecondary)
                
                if let jsonData = try? JSONEncoder().encode(parsedSets),
                   let jsonString = String(data: jsonData, encoding: .utf8) {
                    ScrollView {
                        Text(jsonString)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.appTextPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.appCardBackground)
                            .cornerRadius(8)
                    }
                    .frame(maxHeight: 150)
                } else {
                    Text("Unable to encode to JSON")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color.appBackground)
    }
}

#Preview {
    VoiceInputDebugView(
        transcription: "Set 1: 10 reps at 135 pounds, set 2: 8 reps at 140 pounds",
        parsedSets: [
            ParsedSetInfo(setNumber: 1, reps: 10, weight: 135.0),
            ParsedSetInfo(setNumber: 2, reps: 8, weight: 140.0)
        ],
        isPresented: .constant(true)
    )
}
