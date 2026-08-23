import Foundation

final class DemoMode {
    static let shared = DemoMode()
    private init() {}

    var isActive = false

    // MARK: - Mock User

    static let mockUser = User(
        id: "demo-001",
        name: "Айгерим Нурланова",
        email: "aigerim@demo.kz",
        phone: "+7 (701) 234-56-78",
        avatar: nil,
        role: "user",
        jk_id: "jk-demo-1",
        apartment: "47",
        notifications_enabled: true,
        created_at: 1735689600,
        jk_info: UserJkInfo(
            id: "jk-demo-1",
            name: "ЖК «Атамекен»",
            address: "г. Алматы, ул. Достык, 5",
            chairman: UserJkChairman(
                id: "ch-001",
                name: "Серик Бекжанов",
                email: "serik@jk-atameken.kz"
            )
        )
    )

    // MARK: - Mock Issues (Заявки)

    static let mockIssues: [IssueItem] = {
        let json: [[String: Any]] = [
            [
                "id": "issue-1",
                "resident_id": "demo-001",
                "jk_id": "jk-demo-1",
                "title": "Не работает лифт в 3-м подъезде",
                "description": "Лифт остановился между 4 и 5 этажом, двери не открываются.",
                "category": "elevator",
                "category_label": "Лифт",
                "priority": "urgent",
                "priority_label": "Срочно",
                "status": "in_progress",
                "status_label": "В работе",
                "photos": [String](),
                "videos": [String](),
                "address": "Подъезд 3",
                "created_at": 1754956800,
                "updated_at": 1754960400,
                "resident_name": "Айгерим Нурланова",
                "resident_phone": "+7 (701) 234-56-78",
                "resident_apartment": "47"
            ],
            [
                "id": "issue-2",
                "resident_id": "demo-001",
                "jk_id": "jk-demo-1",
                "title": "Протечка трубы в подвале",
                "description": "В подвале под 2-м подъездом замечена протечка. Лужа около 2 метров.",
                "category": "leak",
                "category_label": "Протечка",
                "priority": "normal",
                "priority_label": "Обычный",
                "status": "open",
                "status_label": "Новая",
                "photos": [String](),
                "videos": [String](),
                "address": "Подвал, подъезд 2",
                "created_at": 1754784000,
                "updated_at": 1754784000,
                "resident_name": "Айгерим Нурланова",
                "resident_phone": "+7 (701) 234-56-78",
                "resident_apartment": "47"
            ],
            [
                "id": "issue-3",
                "resident_id": "demo-001",
                "jk_id": "jk-demo-1",
                "title": "Шум от соседей (кв. 52)",
                "description": "Ежедневный шум после 23:00, громкая музыка и топот.",
                "category": "noise",
                "category_label": "Шум",
                "priority": "normal",
                "priority_label": "Обычный",
                "status": "resolved",
                "status_label": "Решена",
                "photos": [String](),
                "videos": [String](),
                "address": "Кв. 52",
                "resolved_at": 1754438400,
                "created_at": 1753660800,
                "updated_at": 1754438400,
                "resident_name": "Айгерим Нурланова",
                "resident_phone": "+7 (701) 234-56-78",
                "resident_apartment": "47"
            ],
            [
                "id": "issue-4",
                "resident_id": "demo-001",
                "jk_id": "jk-demo-1",
                "title": "Сломана лампочка в коридоре 5-го этажа",
                "description": "Перегорела лампочка у лифта на 5-м этаже, подъезд 1.",
                "category": "damage",
                "category_label": "Повреждение",
                "priority": "normal",
                "priority_label": "Обычный",
                "status": "resolved",
                "status_label": "Решена",
                "photos": [String](),
                "videos": [String](),
                "address": "Подъезд 1, этаж 5",
                "resolved_at": 1754352000,
                "created_at": 1754265600,
                "updated_at": 1754352000,
                "resident_name": "Айгерим Нурланова",
                "resident_phone": "+7 (701) 234-56-78",
                "resident_apartment": "47"
            ],
            [
                "id": "issue-5",
                "resident_id": "demo-001",
                "jk_id": "jk-demo-1",
                "title": "Засор мусоропровода",
                "description": "Мусоропровод не работает на 4–7 этажах. Неприятный запах в подъезде.",
                "category": "trash",
                "category_label": "Мусор",
                "priority": "urgent",
                "priority_label": "Срочно",
                "status": "in_progress",
                "status_label": "В работе",
                "photos": [String](),
                "videos": [String](),
                "address": "Подъезд 2, этажи 4–7",
                "created_at": 1755000000,
                "updated_at": 1755003600,
                "resident_name": "Айгерим Нурланова",
                "resident_phone": "+7 (701) 234-56-78",
                "resident_apartment": "47"
            ]
        ]
        let data = (try? JSONSerialization.data(withJSONObject: json)) ?? Data()
        return (try? JSONDecoder().decode([IssueItem].self, from: data)) ?? []
    }()

    // MARK: - Mock Events & Notifications (Лента)

    static let mockEvents: [EventItem] = [
        EventItem(
            id: "evt-1",
            role: "event",
            role_label: "Событие",
            title: "Общее собрание жильцов",
            description: "Приглашаем всех жильцов на ежегодное собрание. Повестка: отчёт управляющей компании, план ремонтов, выборы совета дома.",
            datetime: 1756080000,
            datetime_formatted: "25 августа 2026, 19:00",
            created_at: 1754870400,
            updated_at: 1754870400,
            author: EventAuthor(id: "ch-001", name: "Серик Бекжанов", email: "serik@jk-atameken.kz")
        ),
        EventItem(
            id: "evt-2",
            role: "event",
            role_label: "Событие",
            title: "Плановое отключение горячей воды",
            description: "Горячая вода будет отключена 15–16 августа с 09:00 до 18:00 в связи с профилактическими работами на теплотрассе.",
            datetime: 1755216000,
            datetime_formatted: "15 августа 2026, 09:00",
            created_at: 1754784000,
            updated_at: 1754784000,
            author: EventAuthor(id: "ch-001", name: "Серик Бекжанов", email: "serik@jk-atameken.kz")
        ),
        EventItem(
            id: "evt-3",
            role: "event",
            role_label: "Событие",
            title: "День открытых дверей в УК",
            description: "20 августа с 10:00 до 16:00 приходите в офис управляющей компании, задайте вопросы и ознакомьтесь с финансовыми отчётами за полугодие.",
            datetime: 1755648000,
            datetime_formatted: "20 августа 2026, 10:00",
            created_at: 1754697600,
            updated_at: 1754697600,
            author: EventAuthor(id: "ch-001", name: "Серик Бекжанов", email: "serik@jk-atameken.kz")
        )
    ]

    static let mockNotifications: [EventItem] = [
        EventItem(
            id: "notif-1",
            role: "notification",
            role_label: "Отчёт",
            title: "Ремонт детской площадки завершён",
            description: "Завершён капитальный ремонт детской площадки. Установлены новые качели, горки и резиновое покрытие. Спасибо за терпение!",
            datetime: nil,
            datetime_formatted: nil,
            created_at: 1754956800,
            updated_at: 1754956800,
            author: EventAuthor(id: "ch-001", name: "Серик Бекжанов", email: "serik@jk-atameken.kz")
        ),
        EventItem(
            id: "notif-2",
            role: "notification",
            role_label: "Отчёт",
            title: "Итоги субботника 5 августа",
            description: "Вывезено 3 куб. м мусора, высажены 12 деревьев. Благодарим всех участников! Фотоотчёт опубликован на доске объявлений.",
            datetime: nil,
            datetime_formatted: nil,
            created_at: 1754352000,
            updated_at: 1754352000,
            author: EventAuthor(id: "ch-001", name: "Серик Бекжанов", email: "serik@jk-atameken.kz")
        ),
        EventItem(
            id: "notif-3",
            role: "notification",
            role_label: "Отчёт",
            title: "Финансовый отчёт за июль 2026",
            description: "Собрано коммунальных платежей: 4 250 000 ₸. Потрачено на содержание дома: 3 980 000 ₸. Подробный отчёт — в офисе УК.",
            datetime: nil,
            datetime_formatted: nil,
            created_at: 1753660800,
            updated_at: 1753660800,
            author: EventAuthor(id: "ch-001", name: "Серик Бекжанов", email: "serik@jk-atameken.kz")
        )
    ]
}
