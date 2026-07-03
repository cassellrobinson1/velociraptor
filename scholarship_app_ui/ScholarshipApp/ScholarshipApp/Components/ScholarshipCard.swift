//
//  ScholarshipCard.swift
//  ScholarshipApp
//
//  Created by Cassell Robinson on 3/13/24.
//

import SwiftUI

struct ScholarshipCard: View {
    var scholarship: Scholarship
    
    var body: some View {
        ZStack(alignment: .topTrailing){
            ZStack(alignment: .bottom){
                Image("Scholarship_App_logo")
                    .resizable()
                    .cornerRadius(10)
                    .frame(width: 180)
                    .scaledToFit()
                
                VStack(alignment: .leading){
                    Text(scholarship.name)
                        .bold()
                    
                    Text("\(scholarship.award)$")
                        .font(.caption)
                }
                .padding()
                .frame(width: 180, alignment: .leading)
                .background(.ultraThinMaterial)
                .cornerRadius(20)
        }
    
        .frame(width: 180, height: 250)
        .shadow(radius: 3)
        
        Button {
            print("Need to add link")
            }label: {
                Image(systemName: "plus")
                    .padding(10)
                    .foregroundColor(.white)
                    .background(.black)
                    .cornerRadius(50)
                    .padding()
            }
            
        }
    }
}

struct ScholarshipCard_Previews: PreviewProvider {
    static var previews: some View{
        ScholarshipCard(scholarship: scholarshipList[0])
    }
}

