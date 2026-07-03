//
//  SplashScreenView.swift
//  ScholarshipApp
//
//  Created by Cassell Robinson on 1/3/24.
//

import SwiftUI

struct SplashScreenView: View {
    @State private var isActive = false
    @State private var size = 0.8
    @State private var opacity = 0.5
    
    var body: some View {
        if isActive {
            ContentView()
        } else {
            ZStack{
                //Color(.purple).ignoresSafeArea()
                VStack{
                    Image("Scholarship_App_logo")
                        .font(.system(size: 140))
                        .foregroundColor(.red)
                    Text("Scholarship App")
                        .font(Font.custom("Baskerville-Bold", size: 40))
                        .foregroundColor(.black.opacity(0.80))
                        .padding(.bottom, 150)
                    Text("Powered by")
                        .font(Font.custom("Baskerville-Bold", size: 30))
                        .foregroundColor(.black.opacity(0.80))
                    Text("CASDAN")
                        .font(Font.custom("Baskerville-Bold", size: 26))
                        .foregroundColor(.black.opacity(0.80))
                    
                }
                
                .scaleEffect(size)
                .opacity(opacity)
                .onAppear {
                    withAnimation(.easeIn(duration: 1.8)){
                        self.size = 1
                        self.opacity = 1.0
                    }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.isActive = true
                }
            }
        }
        
    }
}

struct SplashScreenView_Previews: PreviewProvider {
    static var previews: some View {
        SplashScreenView()
    }
}
