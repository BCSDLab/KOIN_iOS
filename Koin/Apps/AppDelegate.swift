//
//  AppDelegate.swift
//  Koin
//
//  Created by 김나훈 on 1/14/24.
//
import Firebase
import KakaoSDKCommon
import UIKit
import UserNotifications
import SwiftRater


@main
class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    
    var window: UIWindow?
    
    // MARK: - 푸시알림 Warm Start & Cold Start (optional)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let sceneDelegate = response.targetScene?.delegate as? SceneDelegate
        let userInfo = response.notification.request.content.userInfo
        
        sceneDelegate?.appCoordinator?.handleDeepLink { [weak sceneDelegate] in
            sceneDelegate?.handleNotificationData(userInfo: userInfo)
        }
        completionHandler()
    }
    
    // MARK: - 앱 시작시 초기화 메서드
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        KakaoSDK.initSDK(appKey: Bundle.main.kakaoApiKey)
        
        FirebaseApp.configure()
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
        }
        
        application.registerForRemoteNotifications()
        
        Messaging.messaging().delegate = self
        
        SwiftRater.daysUntilPrompt = 7
        SwiftRater.significantUsesUntilPrompt = 10
        //SwiftRater.debugMode = true
        SwiftRater.appLaunched()
        
        return true
    }
    
    // MARK: - APNs 토큰 처리
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    // MARK: - Foreground에서 푸시알림 옵션
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        // 푸시 알림 도착 전역에 알림 (HomeTabbar에서 관찰)
        NotificationCenter.default.post(
            name: NSNotification.Name("Notification Sent"),
            object: nil
        )
        // 현재 보고 있는 채팅방의 푸시는 묵살
        if shouldSuppressForegroundNotification(userInfo: notification.request.content.userInfo) {
            return []
        }
        // 푸시 알림 옵션 반환
        return [[.banner, .list, .sound]]
    }
    
    // MARK: UISceneSession Lifecycle
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
}

extension AppDelegate: MessagingDelegate {
    
    // MARK: - FCM 토큰 처리
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        guard let fcmToken = fcmToken else { return }
        KeychainWorker.shared.create(key: .fcm, token: fcmToken)
    }
}

// MARK: - Foreground 채팅 푸시 묵살 여부
extension AppDelegate {
    private func shouldSuppressForegroundNotification(userInfo: [AnyHashable: Any]) -> Bool {
        guard let sceneDelegate = UIApplication.shared.connectedScenes.first?.delegate as? SceneDelegate,
              let chatViewController = sceneDelegate.navigationController?.topViewController as? ChatRoomHostingController,
              userInfo["notification_type"] as? String == "CHAT_MESSAGE",
              let roomId = userInfo["room_id"] as? String else {
            return false
        }
        return chatViewController.roomId == roomId
    }
}
