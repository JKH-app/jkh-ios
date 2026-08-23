import Foundation

enum UserRole: String {
    case user = "user"
    case admin = "admin"
    case chairman = "chairman"
    case worker = "worker"
    case unknown = ""
}

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

struct RegisterRequest: Encodable {
    let email: String
    let password: String
    let name: String
}

struct User: Codable, Identifiable {
    let id: String
    let name: String
    let email: String
    let phone: String?
    let avatar: String?
    let role: String
    let jk_id: String?
    let apartment: String?
    let notifications_enabled: Bool?
    let created_at: Int?
    let jk_info: UserJkInfo?
}

struct UserJkInfo: Codable {
    let id: String
    let name: String
    let address: String
    let chairman: UserJkChairman?
}

struct UserJkChairman: Codable {
    let id: String
    let name: String
    let email: String
}

struct AuthResponse: Decodable {
    let success: Bool
    let message: String?
    let access_token: String?
    let refresh_token: String?
    let user: User?
    
    enum CodingKeys: String, CodingKey {
        case success
        case message
        case access_token
        case refresh_token
        case user
    }
}

struct ProfileInfoResponse: Decodable {
    let success: Bool
    let message: String?
    let user: User?
}

struct ProfileUpdateRequest: Encodable {
    let name: String?
    let phone: String?
    let avatar: String?
    let notifications_enabled: Bool?
}

struct ProfileUpdatePasswordRequest: Encodable {
    let old_password: String
    let new_password: String
}

struct ProfileApartmentResponse: Decodable {
    let success: Bool
    let apartment: String?
    let jk_id: String?
}

struct ProfileRoleResponse: Decodable {
    let success: Bool
    let role: String?
}

struct RefreshTokenRequest: Encodable {
    let refresh_token: String
}

struct ResidentialComplex: Codable, Identifiable {
    let id: String
    let name: String
    let address: String
}

struct ResidentialComplexSearchRequest: Encodable {
    let search: String
}

struct ResidentialComplexListResponse: Decodable {
    let success: Bool
    let data: [ResidentialComplex]?
    let count: Int?
    let message: String?
    
    // Для обратной совместимости
    var complexes: [ResidentialComplex]? {
        return data
    }
}

struct ApplicationCreateRequest: Encodable {
    let jk_id: String
    let property_type: String
    let owner_type: String
    let apartment: String?
}

struct ApplicationCreateResponse: Decodable {
    let success: Bool
    let message: String?
    let data: ApplicationData?
}

struct ApplicationData: Decodable {
    let id: String
    let jk_id: String
    let property_type: String
    let owner_type: String
    let apartment: String?
    let status: String
    let created_at: Int?
}

struct ApplicationsListResponse: Decodable {
    let success: Bool
    let data: [ApplicationResponseData]?
    let count: Int?
    let message: String?
}

struct ApplicationResponseData: Decodable {
    let id: String
    let jk_id: String
    let jk_name: String?
    let property_type: String
    let property_type_label: String?
    let owner_type: String
    let owner_type_label: String?
    let apartment: String?
    let status: String
    let status_label: String?
    let rejection_reason: String?
    let created_at: Int?
    let updated_at: Int?
}

// MARK: - Events and Notifications

struct EventAuthor: Codable {
    let id: String
    let name: String
    let email: String
}

struct EventItem: Codable, Identifiable {
    let id: String
    let role: String // "event" or "notification"
    let role_label: String?
    let title: String
    let description: String?
    let datetime: Int? // Only for events
    let datetime_formatted: String? // Only for events
    let created_at: Int?
    let updated_at: Int?
    let author: EventAuthor?
}

struct EventListResponse: Decodable {
    let success: Bool
    let data: [EventItem]?
    let count: Int?
    let message: String?
}

// MARK: - Reports

struct ReportAuthor: Codable {
    let id: String
    let name: String
    let email: String
}

struct ReportJk: Codable {
    let id: String
    let name: String
    let address: String
}

struct ReportItem: Codable, Identifiable {
    let id: String
    let title: String
    let description: String
    let filename: String?
    let mime_type: String?
    let has_file: Bool
    let file_url: String?
    let created_at: Int?
    let updated_at: Int?
    let author: ReportAuthor?
    let jk: ReportJk?
}

struct ReportListResponse: Decodable {
    let success: Bool
    let data: [ReportItem]?
    let count: Int?
    let message: String?
}

// MARK: - House/JK Info

struct JkChairman: Codable {
    let id: String
    let name: String
    let email: String
    let phone: String?
}

struct JkInfo: Codable {
    let id: String
    let name: String
    let address: String
    let created_at: Int?
    let chairman: JkChairman?
    let residents_count: Int?
}

struct JkInfoResponse: Decodable {
    let success: Bool
    let data: JkInfo?
    let message: String?
}

// MARK: - Chat

struct ChatMessage: Codable, Identifiable {
    let id: String
    let role: String // "user" or "assistant"
    let content: String
    let timestamp: TimeInterval
    let sources: [ChatSource]?
    
    init(id: String = UUID().uuidString, role: String, content: String, timestamp: TimeInterval = Date().timeIntervalSince1970, sources: [ChatSource]? = nil) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.sources = sources
    }
    
    var date: Date {
        Date(timeIntervalSince1970: timestamp)
    }
}

struct ChatHistoryRequest: Encodable {
    let message: String
    let history: [ChatHistoryItem]
}

struct ChatHistoryItem: Codable {
    let role: String
    let content: String
}

struct ChatMessageResponse: Decodable {
    let success: Bool
    let message: String?
    let error: String?
    let sources: [ChatSource]?
}

struct ChatSource: Codable {
    let title: String?
    let url: String?
}

// MARK: - Chairman Models

struct ChairmanJkStats: Decodable {
    let id: String
    let name: String
    let address: String
    let residents_count: Int
    let pending_applications_count: Int
    let events_count: Int
    let notifications_count: Int
}

struct ChairmanDashboardResponse: Decodable {
    let success: Bool
    let data: ChairmanDashboardData?
    let message: String?
}

struct ChairmanDashboardData: Decodable {
    let jk: ChairmanJkStats
}

struct ChairmanApplicationItem: Decodable, Identifiable {
    let id: String
    let user_id: String
    let user_name: String
    let user_email: String
    let user_phone: String?
    let jk_id: String
    let property_type: String
    let property_type_label: String?
    let owner_type: String
    let owner_type_label: String?
    let apartment: String?
    let status: String
    let status_label: String?
    let rejection_reason: String?
    let created_at: Int?
    let updated_at: Int?
}

struct ChairmanApplicationsResponse: Decodable {
    let success: Bool
    let data: [ChairmanApplicationItem]?
    let count: Int?
    let message: String?
}

struct ChairmanResidentItem: Decodable, Identifiable {
    let id: String
    let name: String
    let email: String
    let phone: String?
    let apartment: String?
    let is_chairman: Bool
}

struct ChairmanResidentsResponse: Decodable {
    let success: Bool
    let data: [ChairmanResidentItem]?
    let count: Int?
    let message: String?
}

struct CreateEventRequest: Encodable {
    let role: String
    let title: String
    let description: String
    let datetime: Int?
}

struct UpdateEventRequest: Encodable {
    let title: String
    let description: String
    let datetime: Int?
}

struct EventActionResponse: Decodable {
    let success: Bool
    let message: String?
    let data: EventItem?
}

struct SimpleActionResponse: Decodable {
    let success: Bool
    let message: String?
}

struct RejectApplicationRequest: Encodable {
    let rejection_reason: String
}

// MARK: - Admin Models

struct AdminStatsData: Decodable {
    let users_count: Int
    let jk_count: Int
    let pending_applications_count: Int
    let events_count: Int
    let chairmen_count: Int
}

struct AdminDashboardResponse: Decodable {
    let success: Bool
    let data: AdminStatsData?
    let message: String?
}

struct AdminUserItem: Decodable, Identifiable {
    let id: String
    let name: String
    let email: String
    let phone: String?
    let role: String?
    let jk_id: String?
    let jk_name: String?
    let apartment: String?
    let is_chairman: Bool?
    let created_at: Int?
}

struct AdminUsersResponse: Decodable {
    let success: Bool
    let data: [AdminUserItem]?
    let count: Int?
    let message: String?
}

struct AdminUserResponse: Decodable {
    let success: Bool
    let data: AdminUserItem?
    let message: String?
}

struct AdminUpdateUserRequest: Encodable {
    let name: String?
    let email: String?
    let phone: String?
    let role: String?
}

struct AdminJkChairman: Decodable {
    let id: String
    let name: String
    let email: String
    let phone: String?
}

struct AdminJkItem: Decodable, Identifiable {
    let id: String
    let name: String
    let address: String
    let chairman: AdminJkChairman?
    let residents_count: Int?
    let pending_applications_count: Int?
    let created_at: Int?
}

struct AdminJkListResponse: Decodable {
    let success: Bool
    let data: [AdminJkItem]?
    let count: Int?
    let message: String?
}

struct AdminEventItem: Decodable, Identifiable {
    let id: String
    let role: String
    let role_label: String?
    let title: String?
    let description: String?
    let datetime: Int?
    let datetime_formatted: String?
    let jk_name: String?
    let created_at: Int?
}

struct AdminEventsResponse: Decodable {
    let success: Bool
    let data: [AdminEventItem]?
    let count: Int?
    let message: String?
}

struct AdminReportItem: Decodable, Identifiable {
    let id: String
    let title: String
    let description: String
    let filename: String?
    let has_file: Bool
    let jk_name: String?
    let created_at: Int?
}

struct AdminReportsResponse: Decodable {
    let success: Bool
    let data: [AdminReportItem]?
    let count: Int?
    let message: String?
}

struct AdminApplicationItem: Decodable, Identifiable {
    let id: String
    let user_name: String
    let user_email: String
    let jk_name: String?
    let property_type: String
    let property_type_label: String?
    let owner_type: String
    let owner_type_label: String?
    let apartment: String?
    let status: String
    let status_label: String?
    let rejection_reason: String?
    let created_at: Int?
}

struct AdminApplicationsResponse: Decodable {
    let success: Bool
    let data: [AdminApplicationItem]?
    let count: Int?
    let message: String?
}

// MARK: - Vote Models

struct VoteOption: Codable, Identifiable {
    let id: String
    let text: String
    let votes_count: Int
    let percentage: Int
    let voters: [VoteVoter]?
}

struct VoteVoter: Codable, Identifiable {
    let id: String
    let name: String
}

struct VoteItem: Codable, Identifiable {
    let id: String
    let jk_id: String?
    let title: String
    let description: String?
    let is_anonymous: Bool
    let status: String
    let options: [VoteOption]
    let total_votes: Int
    let user_voted_option_id: String?
    let has_voted: Bool
    let ends_at: Int?
    let ends_at_formatted: String?
    let created_at: Int?

    var isActive: Bool { status == "active" }
}

struct VoteListResponse: Decodable {
    let success: Bool
    let data: [VoteItem]?
    let count: Int?
    let message: String?
}

struct VoteActionResponse: Decodable {
    let success: Bool
    let data: VoteItem?
    let message: String?
}

struct VoteSubmitRequest: Encodable {
    let vote_id: String
    let option_id: String
}

struct CreateVoteRequest: Encodable {
    let jk_id: String?
    let title: String
    let description: String
    let is_anonymous: Bool
    let options: [String]
    let ends_at: Int?
}

struct AdminVoteListItem: Decodable, Identifiable {
    let id: String
    let jk_id: String?
    let jk_name: String?
    let title: String
    let description: String?
    let is_anonymous: Bool
    let status: String
    let options_count: Int
    let total_votes: Int
    let created_at: Int?
    let ends_at: Int?
}

struct AdminVoteListResponse: Decodable {
    let success: Bool
    let data: [AdminVoteListItem]?
    let count: Int?
    let message: String?
}

// MARK: - Worker Models

enum WorkerSpec: String, CaseIterable {
    case plumber, electrician, carpenter, painter, welder, locksmith, cleaner, other

    var label: String {
        switch self {
        case .plumber: return "Сантехник"
        case .electrician: return "Электрик"
        case .carpenter: return "Плотник"
        case .painter: return "Маляр"
        case .welder: return "Сварщик"
        case .locksmith: return "Слесарь"
        case .cleaner: return "Уборщик"
        case .other: return "Другое"
        }
    }

    var emoji: String {
        switch self {
        case .plumber: return "🔧"
        case .electrician: return "💡"
        case .carpenter: return "🪚"
        case .painter: return "🎨"
        case .welder: return "🔥"
        case .locksmith: return "🔑"
        case .cleaner: return "🧹"
        case .other: return "🛠️"
        }
    }
}

struct WorkerLocation: Codable {
    let city: String?
    let district: String?
    let address: String?
}

struct WorkerProfile: Codable, Identifiable {
    let id: String
    let userId: String
    let name: String?
    let phone: String?
    let avatar: String?
    let specializations: [String]
    let location: WorkerLocation?
    let radiusKm: Int
    let isAvailable: Bool
    let rating: Double
    let completedJobs: Int
    var distanceKm: Double?

    enum CodingKeys: String, CodingKey {
        case id, name, phone, avatar, specializations, location, rating
        case userId = "user_id"
        case radiusKm = "radius_km"
        case isAvailable = "is_available"
        case completedJobs = "completed_jobs"
        case distanceKm = "distance_km"
    }
}

struct WorkerListResponse: Codable {
    let success: Bool
    let data: [WorkerProfile]
    let count: Int
}

struct WorkerResponse: Codable {
    let success: Bool
    let data: WorkerProfile
}

struct WorkerRequestItem: Codable, Identifiable {
    let id: String
    let residentId: String
    let workerId: String
    let type: String
    let description: String?
    let address: String?
    let status: String
    let statusLabel: String
    let reviewRating: Int?
    let reviewText: String?
    let createdAt: Int
    let updatedAt: Int

    enum CodingKeys: String, CodingKey {
        case id, type, description, address, status
        case residentId = "resident_id"
        case workerId = "worker_id"
        case statusLabel = "status_label"
        case reviewRating = "review_rating"
        case reviewText = "review_text"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct WorkerRequestListResponse: Codable {
    let success: Bool
    let data: [WorkerRequestItem]
    let count: Int
}

struct WorkerRequestResponse: Codable {
    let success: Bool
    let data: WorkerRequestItem
}

struct WorkerUpdateItem: Codable, Identifiable {
    let id: String
    let requestId: String
    let workerId: String
    let message: String?
    let photoUrl: String?
    let createdAt: Int

    enum CodingKeys: String, CodingKey {
        case id, message
        case requestId = "request_id"
        case workerId = "worker_id"
        case photoUrl = "photo_url"
        case createdAt = "created_at"
    }
}

struct WorkerUpdateListResponse: Codable {
    let success: Bool
    let data: [WorkerUpdateItem]
    let count: Int
}

struct WorkerUpdateResponse: Codable {
    let success: Bool
    let data: WorkerUpdateItem
}

// MARK: - Worker request bodies

struct RegisterWorkerRequestBody: Encodable {
    let specializations: [String]
    let is_available: Bool
    let radius_km: Int
}

struct ToggleAvailabilityBody: Encodable {
    let is_available: Bool
}

struct CreateWorkerRequestBody: Encodable {
    let worker_id: String
    let type: String
    let description: String?
    let address: String?
}

struct UpdateWorkerRequestStatusBody: Encodable {
    let status: String
}

struct ReviewWorkerRequestBody: Encodable {
    let rating: Int
    let text: String?
}

struct WorkerUpdateMessageBody: Encodable {
    let message: String
}

// MARK: - Issue Models

enum IssueCategory: String, CaseIterable, Codable {
    case noise, leak, elevator, trash, damage, emergency, other

    var label: String {
        switch self {
        case .noise: return "Шум"
        case .leak: return "Протечка"
        case .elevator: return "Лифт"
        case .trash: return "Мусор"
        case .damage: return "Повреждение"
        case .emergency: return "Экстренное"
        case .other: return "Другое"
        }
    }

    var emoji: String {
        switch self {
        case .noise: return "🔊"
        case .leak: return "💧"
        case .elevator: return "🛗"
        case .trash: return "🗑️"
        case .damage: return "🔨"
        case .emergency: return "🆘"
        case .other: return "📋"
        }
    }
}

enum IssuePriority: String, Codable {
    case normal, urgent, emergency
}

struct IssueItem: Codable, Identifiable {
    let id: String
    let residentId: String
    let jkId: String?
    let title: String
    let description: String?
    let category: String
    let categoryLabel: String
    let priority: String
    let priorityLabel: String
    let status: String
    let statusLabel: String
    let photos: [String]
    let videos: [String]
    let address: String?
    let assignedTo: String?
    let resolvedAt: Int?
    let createdAt: Int
    let updatedAt: Int
    let residentName: String?
    let residentPhone: String?
    let residentApartment: String?

    enum CodingKeys: String, CodingKey {
        case id, title, description, category, priority, status, photos, videos, address
        case residentId = "resident_id"
        case jkId = "jk_id"
        case categoryLabel = "category_label"
        case priorityLabel = "priority_label"
        case statusLabel = "status_label"
        case assignedTo = "assigned_to"
        case resolvedAt = "resolved_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case residentName = "resident_name"
        case residentPhone = "resident_phone"
        case residentApartment = "resident_apartment"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self, forKey: .id)
        residentId    = try c.decode(String.self, forKey: .residentId)
        jkId          = try c.decodeIfPresent(String.self, forKey: .jkId)
        title         = try c.decode(String.self, forKey: .title)
        description   = try c.decodeIfPresent(String.self, forKey: .description)
        category      = try c.decode(String.self, forKey: .category)
        categoryLabel = try c.decode(String.self, forKey: .categoryLabel)
        priority      = try c.decode(String.self, forKey: .priority)
        priorityLabel = try c.decode(String.self, forKey: .priorityLabel)
        status        = try c.decode(String.self, forKey: .status)
        statusLabel   = try c.decode(String.self, forKey: .statusLabel)
        photos        = (try? c.decode([String].self, forKey: .photos)) ?? []
        videos        = (try? c.decode([String].self, forKey: .videos)) ?? []
        address       = try c.decodeIfPresent(String.self, forKey: .address)
        assignedTo    = try c.decodeIfPresent(String.self, forKey: .assignedTo)
        resolvedAt    = try c.decodeIfPresent(Int.self, forKey: .resolvedAt)
        createdAt     = try c.decode(Int.self, forKey: .createdAt)
        updatedAt     = try c.decode(Int.self, forKey: .updatedAt)
        residentName      = try c.decodeIfPresent(String.self, forKey: .residentName)
        residentPhone     = try c.decodeIfPresent(String.self, forKey: .residentPhone)
        residentApartment = try c.decodeIfPresent(String.self, forKey: .residentApartment)
    }

    var isEmergency: Bool { priority == "emergency" }
}

struct IssueListResponse: Codable {
    let success: Bool
    let data: [IssueItem]
    let count: Int
}

struct IssueResponse: Codable {
    let success: Bool
    let data: IssueItem
}

