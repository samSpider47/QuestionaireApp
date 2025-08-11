//
//  Question.swift
//  QuestionnaireApp
//
//  Created by Shyam Alanghat on 11/08/25.
//

import Foundation

struct Country: Codable, Identifiable, Hashable {
    let country_name: String
    let id: Int
}

struct Question: Codable, Identifiable {
    private let _uuid = UUID()
    let answer_id: Int
    let countries: [Country]
    let country_code: String

    var id: UUID { _uuid }

    private enum CodingKeys: String, CodingKey {
        case answer_id, countries, country_code
    }
}

struct QuestionList: Codable {
    let questions: [Question]
}


