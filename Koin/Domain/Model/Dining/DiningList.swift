//
//  DiningList.swift
//  koin
//
//  Created by 홍기정 on 10/11/26.
//

import Foundation

struct DiningList: Equatable {
    let date: Date
    let diningType: DiningType
    var items: [DiningItem]
}
