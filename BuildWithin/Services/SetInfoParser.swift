//
//  SetInfoParser.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import Foundation

struct ParsedSetInfo: Codable {
    let setNumber: Int
    let reps: Int?
    let weight: Double?
}

struct SetInfoParser {
    static func parse(_ text: String) -> [ParsedSetInfo] {
        let normalizedText = text.lowercased()
        var results: [ParsedSetInfo] = []
        
        // Pattern 1: "set 1: 10 reps at 135 pounds"
        // Pattern 2: "set 1, 10 reps, 135 pounds"
        // Pattern 3: "first set: 10 reps, 135 pounds"
        // Pattern 4: "10 reps 135 pounds for set 1"
        // Pattern 5: Sequential without set numbers: "10 reps 135, 8 reps 140"
        
        // Try to find explicit set numbers first
        let setNumberPattern = #"(?:set|set\s+number)\s*(\d+)|(?:first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth)\s+set"#
        let repsPattern = #"(\d+)\s*(?:reps?|repetitions?)"#
        let weightPattern = #"(\d+(?:\.\d+)?)\s*(?:pounds?|lbs?|kg|kilograms?)"#
        
        // Extract all set numbers mentioned
        let setNumberRegex = try? NSRegularExpression(pattern: setNumberPattern, options: .caseInsensitive)
        let repsRegex = try? NSRegularExpression(pattern: repsPattern, options: .caseInsensitive)
        let weightRegex = try? NSRegularExpression(pattern: weightPattern, options: .caseInsensitive)
        
        let nsString = normalizedText as NSString
        let fullRange = NSRange(location: 0, length: nsString.length)
        
        // Find all set number mentions
        var setMentions: [(number: Int, range: NSRange)] = []
        
        if let setRegex = setNumberRegex {
            let matches = setRegex.matches(in: normalizedText, options: [], range: fullRange)
            for match in matches {
                if match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: normalizedText) {
                    if let number = Int(normalizedText[range]) {
                        setMentions.append((number: number, range: match.range))
                    }
                } else {
                    // Handle ordinal words
                    let matchText = nsString.substring(with: match.range).lowercased()
                    let number = ordinalToNumber(matchText)
                    if number > 0 {
                        setMentions.append((number: number, range: match.range))
                    }
                }
            }
        }
        
        // If we found explicit set numbers, parse each set separately
        if !setMentions.isEmpty {
            // Sort by position in text
            setMentions.sort { $0.range.location < $1.range.location }
            
            for (index, mention) in setMentions.enumerated() {
                let startLocation = mention.range.location
                let endLocation = index < setMentions.count - 1 
                    ? setMentions[index + 1].range.location 
                    : nsString.length
                
                let setRange = NSRange(location: startLocation, length: endLocation - startLocation)
                let setText = nsString.substring(with: setRange)
                
                let reps = extractReps(from: setText, regex: repsRegex)
                let weight = extractWeight(from: setText, regex: weightRegex)
                
                results.append(ParsedSetInfo(
                    setNumber: mention.number,
                    reps: reps,
                    weight: weight
                ))
            }
        } else {
            // No explicit set numbers - assume sequential order
            // Split by common delimiters: comma, "and", "then"
            let delimiters = [",", " and ", " then ", " next "]
            var segments = [normalizedText]
            
            for delimiter in delimiters {
                var newSegments: [String] = []
                for segment in segments {
                    newSegments.append(contentsOf: segment.components(separatedBy: delimiter))
                }
                segments = newSegments
            }
            
            // Parse each segment
            for (index, segment) in segments.enumerated() {
                let trimmed = segment.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                
                let reps = extractReps(from: trimmed, regex: repsRegex)
                let weight = extractWeight(from: trimmed, regex: weightRegex)
                
                // Only add if we found at least reps or weight
                if reps != nil || weight != nil {
                    results.append(ParsedSetInfo(
                        setNumber: index + 1,
                        reps: reps,
                        weight: weight
                    ))
                }
            }
        }
        
        return results
    }
    
    private static func extractReps(from text: String, regex: NSRegularExpression?) -> Int? {
        guard let regex = regex else { return nil }
        let nsString = text as NSString
        let range = NSRange(location: 0, length: nsString.length)
        
        if let match = regex.firstMatch(in: text, options: [], range: range),
           match.numberOfRanges > 1,
           let repsRange = Range(match.range(at: 1), in: text),
           let reps = Int(text[repsRange]) {
            return reps
        }
        return nil
    }
    
    private static func extractWeight(from text: String, regex: NSRegularExpression?) -> Double? {
        guard let regex = regex else { return nil }
        let nsString = text as NSString
        let range = NSRange(location: 0, length: nsString.length)
        
        if let match = regex.firstMatch(in: text, options: [], range: range),
           match.numberOfRanges > 1,
           let weightRange = Range(match.range(at: 1), in: text),
           let weight = Double(text[weightRange]) {
            return weight
        }
        return nil
    }
    
    private static func ordinalToNumber(_ text: String) -> Int {
        let ordinals: [String: Int] = [
            "first": 1,
            "second": 2,
            "third": 3,
            "fourth": 4,
            "fifth": 5,
            "sixth": 6,
            "seventh": 7,
            "eighth": 8,
            "ninth": 9,
            "tenth": 10
        ]
        return ordinals[text.lowercased()] ?? 0
    }
}
