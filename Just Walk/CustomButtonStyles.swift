//
//  CustomButtonStyles.swift
//  Just Walk
//
//  Created by Atul Nitin on 11/11/26.
//

import SwiftUI;

struct homeScreenBig: ButtonStyle{
    
    func makeBody(configuration: Configuration) -> some View {
        configuration
            .label
            .foregroundStyle(notQuiteWhite)
            .padding()
            // Size relative to the enclosing container (window, scroll view, etc.) instead of the deprecated UIScreen.main
            .containerRelativeFrame([.horizontal, .vertical]) { length, axis in
                axis == .horizontal ? length * 0.9 : length * 0.25
            }
            // Background goes after the frame so it fills the full button size, not just the label
            .background(gentlePurple, in: .rect(cornerRadius: 10))
            .contentShape(.rect(cornerRadius: 10))
            .font(.title2)
        
    }
}

struct scheduledPassButton: ButtonStyle{//has toggle!!!
    
    func makeBody(configuration: Configuration) -> some View {
        configuration
            .label
            .foregroundStyle(notQuiteWhite)
            .padding()
            // Size relative to the enclosing container (window, scroll view, etc.) instead of the deprecated UIScreen.main
            .containerRelativeFrame([.horizontal, .vertical], alignment:.leading) { length, axis in
                axis == .horizontal ? length * 0.9 : length * 0.1
            }
            // Background goes after the frame so it fills the full button size, not just the label
            .background(gentlePurple, in: .rect(cornerRadius: 10))
            .contentShape(.rect(cornerRadius: 10))
            .font(.title2)
            
            
        
    }
}
