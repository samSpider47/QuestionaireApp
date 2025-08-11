//
//  HeaderView.swift
//  QuestionnaireApp
//
//  Created by Shyam Alanghat on 11/08/25.
//

import SwiftUI


struct CustomHeaderView: View {
    var body: some View {
        Rectangle()
            .fill(Color(hex: "#FF7043"))
            .frame(height: 80)
    }
}

struct CustomHeaderView_Previews: PreviewProvider {
    static var previews: some View {
        CustomHeaderView()
    }
}
