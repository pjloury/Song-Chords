//
//  ContentView.swift
//  Song Chords
//
//  Created by PJ Loury on 8/15/25.
//

import SwiftUI
import CoreMIDI

struct ContentView: View {
    @StateObject private var midiManager = MIDIManager()
    @State private var showSideMenu = false
    
    var body: some View {
        HStack(spacing: 0) {
            // Main Content
            VStack(spacing: 20) {
                // Header with menu button
                HStack {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showSideMenu.toggle()
                        }
                    }) {
                        Image(systemName: "line.3.horizontal")
                            .font(.title)
                            .foregroundColor(.blue)
                            .padding(8)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.borderless)
                    .help("Open Settings")
                    
                    Spacer()
                    
                    Text("Song Chords")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Spacer()
                    
                    // Placeholder to balance the layout
                    Color.clear
                        .frame(width: 44, height: 44)
                }
                
                // Song Search and Chord Progression Options (Mutually Exclusive)
                VStack(spacing: 15) {
                    // Song Search with OpenAI
                    VStack(spacing: 12) {
                        Text("🎵 Choose a Chord Progression")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 12) {
                            // Search Bar (Narrower)
                            HStack {
                                TextField("Search for a song...", text: $midiManager.searchQuery)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(maxWidth: 300)
                                    .onSubmit {
                                        Task {
                                            await midiManager.searchSongChords()
                                        }
                                    }
                                
                                Button("Search") {
                                    Task {
                                        await midiManager.searchSongChords()
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(midiManager.isSearching)
                                
                                Text("OR")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 8)
                                
                                Button("Random Progression") {
                                    midiManager.selectRandomProgression()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                                
                                Button("Random Song") {
                                    Task {
                                        await midiManager.selectRandomSong()
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.purple)
                            }
                            
                            if midiManager.isSearching {
                                ProgressView("Searching...")
                                    .progressViewStyle(.circular)
                            }
                            
                            if !midiManager.searchError.isEmpty {
                                Text(midiManager.searchError)
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                            
                            // Search Results
                            if !midiManager.searchResults.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Search Results:")
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    
                                    ForEach(midiManager.searchResults, id: \.name) { progression in
                                        Button(action: {
                                            midiManager.currentProgression = progression
                                            midiManager.progressionProgress = 0
                                            midiManager.showProgressionMode = true
                                            midiManager.searchResults = [] // Clear results after selection
                                            midiManager.successfullyPlayedChords.removeAll() // Reset highlighting
                                        }) {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(progression.name)
                                                    .font(.body)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(.primary)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                
                                                Text("Progression: \(progression.chordProgressionNotation)")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                
                                                Text("Chords: \(progression.chords.map { $0.name }.joined(separator: " - "))")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                            .padding(.vertical, 8)
                                            .padding(.horizontal, 12)
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(8)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.top, 10)
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                }
                
                // Chord Progression Practice
                if midiManager.showProgressionMode {
                    VStack(spacing: 15) {
                        VStack(spacing: 8) {
                            Text("Practice Mode: \(midiManager.currentProgression?.name ?? "")")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            if let progression = midiManager.currentProgression {
                                Text("Progression: \(progression.chordProgressionNotation)")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.primary)
                            }
                        }
                        
                        // Horizontal chord display
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 15) {
                                ForEach(Array(midiManager.currentProgression?.chords.enumerated() ?? [].enumerated()), id: \.offset) { index, chord in
                                    let isCurrentlyPlaying = index == midiManager.currentlyPlayingChordIndex
                                    let isSuccessfullyPlayed = midiManager.successfullyPlayedChords.contains(index)
                                    
                                    VStack(spacing: 8) {
                                        // Chord name
                                        Text(chord.name)
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundColor(isCurrentlyPlaying ? .yellow : (isSuccessfullyPlayed ? .white : .primary))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(isCurrentlyPlaying ? Color.green : (isSuccessfullyPlayed ? Color.green : Color.clear))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 8)
                                                            .stroke(isCurrentlyPlaying ? Color.yellow : Color.clear, lineWidth: 3)
                                                    )
                                            )
                                        
                                        // Chord notes
                                        Text("(\(chord.notes.joined(separator: ", ")))")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                            .italic()
                                            .multilineTextAlignment(.center)
                                        
                                        // Show progression notation for this position
                                        if let progression = midiManager.currentProgression {
                                            let notationComponents = progression.chordProgressionNotation.components(separatedBy: "-")
                                            if index < notationComponents.count {
                                                Text(notationComponents[index])
                                                    .font(.title3)
                                                    .fontWeight(.bold)
                                                    .foregroundColor(.blue)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 6)
                                                    .background(Color.blue.opacity(0.1))
                                                    .cornerRadius(6)
                                            }
                                        }
                                    }
                                    .frame(minWidth: 120, minHeight: 120)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        
                        Button("Reset Progression") {
                            midiManager.resetProgression()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                }
                
                // Current Playing Status
                VStack(spacing: 15) {
                    Text("Current Playing Status")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 20) {
                        // Active Notes Display
                        VStack(spacing: 8) {
                            Text("Active Notes")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            if midiManager.activeNotes.isEmpty {
                                Text("No keys pressed")
                                    .foregroundColor(.secondary)
                                    .italic()
                            } else {
                                HStack(spacing: 8) {
                                    ForEach(midiManager.activeNotes, id: \.self) { note in
                                        Text(note)
                                            .font(.title2)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.blue.opacity(0.2))
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 80)
                        
                        // Current Chord Display
                        VStack(spacing: 8) {
                            Text("Current Chord")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            if midiManager.currentChord.isEmpty {
                                Text("Play some notes to see the chord")
                                    .foregroundColor(.secondary)
                                    .italic()
                            } else {
                                VStack(spacing: 4) {
                                    Text(midiManager.currentChord)
                                        .font(.title)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)
                                    
                                    Text(midiManager.chordType)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 80)
                    }
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                .frame(minHeight: 140)
                
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity)
            
            // Side Menu
            if showSideMenu {
                VStack(spacing: 20) {
                    // Header
                    HStack {
                        Text("Settings")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Spacer()
                        
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showSideMenu.toggle()
                            }
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }
                    
                    // MIDI Device Setup
                    VStack(alignment: .leading, spacing: 15) {
                        Text("MIDI Device Setup")
                            .font(.headline)
                        
                        VStack(spacing: 10) {
                            HStack {
                                Text("Status:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Circle()
                                    .fill(midiManager.isConnected ? Color.green : Color.red)
                                    .frame(width: 8, height: 8)
                                
                                Text(midiManager.isConnected ? "Connected" : "Disconnected")
                                    .font(.subheadline)
                                    .foregroundColor(midiManager.isConnected ? .green : .red)
                                
                                Spacer()
                                
                                Button("🔄") {
                                    midiManager.refreshMIDIDevices()
                                }
                                .buttonStyle(.borderless)
                                .help("Refresh MIDI devices")
                            }
                            
                            if !midiManager.availableDevices.isEmpty {
                                VStack(spacing: 8) {
                                    ForEach(midiManager.availableDevices, id: \.id) { device in
                                        HStack {
                                            Circle()
                                                .fill(midiManager.connectedDevices.contains(where: { $0.id == device.id }) ? Color.green : Color.red)
                                                .frame(width: 8, height: 8)
                                            
                                            Text(device.name)
                                                .font(.subheadline)
                                            
                                            Spacer()
                                            
                                            if midiManager.connectedDevices.contains(where: { $0.id == device.id }) {
                                                Text("Connected")
                                                    .font(.caption)
                                                    .foregroundColor(.green)
                                            } else {
                                                Button("Connect") {
                                                    midiManager.connectToDevice(device)
                                                }
                                                .buttonStyle(.bordered)
                                                .controlSize(.small)
                                            }
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(NSColor.controlBackgroundColor))
                                        .cornerRadius(6)
                                    }
                                }
                            }
                            
                            if !midiManager.audioStatus.isEmpty {
                                Text("Audio: \(midiManager.audioStatus)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                    
                    // OpenAI API Key Management
                    VStack(alignment: .leading, spacing: 15) {
                        Text("OpenAI API Key")
                            .font(.headline)
                        
                        VStack(spacing: 10) {
                            HStack {
                                Text("Status:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Circle()
                                    .fill(midiManager.getStoredAPIKey().isEmpty ? Color.red : Color.green)
                                    .frame(width: 8, height: 8)
                                
                                Text(midiManager.getStoredAPIKey().isEmpty ? "Not Set" : "Configured")
                                    .font(.subheadline)
                                    .foregroundColor(midiManager.getStoredAPIKey().isEmpty ? .red : .green)
                            }
                            
                            SecureField("sk-...", text: Binding(
                                get: { midiManager.getStoredAPIKey() },
                                set: { midiManager.setOpenAIAPIKey($0) }
                            ))
                            .textFieldStyle(.roundedBorder)
                            
                            Text("Get your API key from [openai.com](https://openai.com/api/)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                    
                    Spacer()
                }
                .padding()
                .frame(width: 350)
                .background(Color(NSColor.windowBackgroundColor))
                .transition(.move(edge: .trailing))
            }
        }
        .padding()
        .frame(minWidth: 800, minHeight: 700)
    }
}

#Preview {
    ContentView()
}
