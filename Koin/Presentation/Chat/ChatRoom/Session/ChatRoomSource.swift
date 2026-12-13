//
//  ChatRoomSource.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

enum ChatRoomSource {
    case room(roomId: String)
    case lostItem(articleId: Int, chatRoomId: Int)
    case callVan(postId: Int)
    case recruitTeam(recruitmentId: Int, chatRoomId: Int)
    case recruitDirect(recruitmentId: Int, applicationId: Int)
}
