//
//  Scholarship.swift
//  ScholarshipApp
//
//  Created by Cassell Robinson on 3/13/24.
//

import Foundation

struct Scholarship: Identifiable {
    var id = UUID()
    var name: String
    var description: String
    var url: String
    var award: Double
}

var scholarshipList = [Scholarship(name: "Test 1", description: "Test description", url: "www.google.com", award: 2.00),
                       Scholarship(name: "Test 2", description: "Test description", url: "www.google.com", award: 211.00),
                       Scholarship(name: "Test 3", description: "Test description", url: "www.google.com", award: 2345.00),
                       Scholarship(name: "Test 4", description: "Test description", url: "www.google.com", award: 245.00),
                       Scholarship(name: "Test 5", description: "Test description", url: "www.google.com", award: 209.00),
                       Scholarship(name: "Test 6", description: "Test description", url: "www.google.com", award: 2999.00),
                       Scholarship(name: "Test 7", description: "Test description", url: "www.google.com", award: 2345.00),
                       Scholarship(name: "Test 8", description: "Test description", url: "www.google.com", award: 2567.00),
                       Scholarship(name: "Test 9", description: "Test description", url: "www.google.com", award: 2123.00),
                       Scholarship(name: "Test 10", description: "Test description", url: "www.google.com", award: 21111.00),
                       Scholarship(name: "Test 11", description: "Test description", url: "www.google.com", award: 223334.00),]
