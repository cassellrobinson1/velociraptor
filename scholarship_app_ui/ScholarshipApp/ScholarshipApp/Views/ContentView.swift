//
//  ContentView.swift
//  ScholarshipApp
//
//  Created by Cassell Robinson on 9/1/23.
//

import SwiftUI

struct ContentView: View {
    var columns = [GridItem(.adaptive(minimum: 160), spacing: 20)]
    
    var body: some View {
        //        ZStack {
        //            Color("app_background")
        //                .ignoresSafeArea()
        //            Text("Scholarship App")
        //                .foregroundColor(.white)
        //                .font(.system(size: 30))
        //            VStack(alignment: .center){
        //                HStack{
        //                    Image("Scholarship_App_logo").resizable().frame(width: 80, height: 80)
        //                }.padding(.leading, -200)
        //            }.padding(.bottom, 650)
        ZStack{
            NavigationView{
                
                ScrollView{
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(scholarshipList, id: \.id){ scholarship in
                            ScholarshipCard(scholarship: scholarship)
                            
                        }
                    }.padding()
                }.navigationTitle(Text("Scholarship App"))
                    .toolbar{
                        Image("Scholarship_App_logo").resizable().frame(width: 50, height: 50)
                    }
            }//.navigationViewStyle(StackNavigationViewStyle)
        }
    }
}
            
            

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
