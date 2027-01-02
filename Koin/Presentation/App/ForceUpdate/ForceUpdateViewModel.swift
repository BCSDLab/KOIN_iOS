//
//  ForceUpdateViewModel.swift
//  koin
//
//  Created by 김나훈 on 10/16/24.
//

import Combine

final class ForceUpdateViewModel: ViewModelProtocol {
    
    enum Input {
        case logEvent(EventLabelType, Any)
    }
    typealias Output = Never
    
    private var subscriptions: Set<AnyCancellable> = []
    private let logAnalyticsEventUseCase: LogAnalyticsEventUseCase
    
    init(logAnalyticsEventUseCase: LogAnalyticsEventUseCase) {
        self.logAnalyticsEventUseCase = logAnalyticsEventUseCase
    }
    
    func transform(with input: AnyPublisher<Input, Never>) -> AnyPublisher<Output, Never> {
        input.sink { [weak self] input in
            switch input {
            case let .logEvent(label, value):
                self?.logAnalyticsEventUseCase.execute(label: label, value: value)
            }
        }.store(in: &subscriptions)
        return Empty<Output, Never>().eraseToAnyPublisher()
    }
}
