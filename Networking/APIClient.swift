import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case network(URLError)
    case server(statusCode: Int, message: String?)
    case decoding(Error)
    case unknown
    case api(message: String?)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .network(let error):
            return error.localizedDescription
        case .server(let statusCode, let message):
            return message ?? "Server error (\(statusCode))"
        case .decoding:
            return "Failed to decode response"
        case .unknown:
            return "Something went wrong"
        case .api(let message):
            return message ?? "Request failed"
        }
    }
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

struct APIEndpoint {
    let path: String

    var url: URL? {
        let parts = path.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)
        let pathPart = String(parts[0])
        let queryString = parts.count > 1 ? String(parts[1]) : nil

        let base = APIClient.baseURL.appendingPathComponent(pathPart)

        guard let queryString, !queryString.isEmpty else { return base }

        guard var components = URLComponents(url: base, resolvingAgainstBaseURL: false) else {
            return base
        }

        var items: [URLQueryItem] = components.queryItems ?? []
        for pair in queryString.split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1)
            let name = String(kv[0])
            let value = kv.count > 1 ? String(kv[1]) : nil
            items.append(URLQueryItem(name: name, value: value))
        }
        components.queryItems = items

        return components.url
    }
}

struct APIErrorPayload: Decodable {
    let code: Int?
    let message: String?
    let success: Bool?
}

private struct AnyEncodable: Encodable {
    private let encodable: any Encodable

    init(_ encodable: any Encodable) {
        self.encodable = encodable
    }

    func encode(to encoder: Encoder) throws {
        try encodable.encode(to: encoder)
    }
}

final class APIClient {
    static let shared = APIClient()
    static let baseURL = AppConfig.apiBaseURL

    private let session: URLSession
    private let jsonDecoder: JSONDecoder
    private let jsonEncoder: JSONEncoder

    init(session: URLSession = .shared) {
        self.session = session
        self.jsonDecoder = JSONDecoder()
        self.jsonEncoder = JSONEncoder()
    }

    func request<T: Decodable>(
        _ endpoint: APIEndpoint,
        method: HTTPMethod = .get,
        body: (any Encodable)? = nil,
        headers: [String: String] = [:]
    ) async throws -> T {
        guard let url = endpoint.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.allHTTPHeaderFields = headers
        request.addValue("application/json", forHTTPHeaderField: "Accept")

        if let body {
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")
            do {
                request.httpBody = try jsonEncoder.encode(AnyEncodable(body))
            } catch {
                throw APIError.decoding(error)
            }
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if let urlError = error as? URLError {
                throw APIError.network(urlError)
            }
            throw APIError.unknown
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.unknown
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorPayload = try? jsonDecoder.decode(APIErrorPayload.self, from: data)
            throw APIError.server(statusCode: httpResponse.statusCode, message: errorPayload?.message)
        }

        do {
            return try jsonDecoder.decode(T.self, from: data)
        } catch let decodingError as DecodingError {
            throw APIError.decoding(decodingError)
        } catch {
            throw APIError.unknown
        }
    }

    func login(email: String, password: String) async throws -> AuthResponse {
        let endpoint = APIEndpoint(path: "auth/login")
        let payload = LoginRequest(email: email, password: password)
        return try await self.request(endpoint, method: .post, body: payload)
    }
    
    func register(email: String, password: String, name: String) async throws -> AuthResponse {
        let endpoint = APIEndpoint(path: "auth/register")
        let payload = RegisterRequest(email: email, password: password, name: name)
        return try await self.request(endpoint, method: .post, body: payload)
    }
    
    func refreshToken(refreshToken: String) async throws -> AuthResponse {
        let endpoint = APIEndpoint(path: "auth/refresh")
        let payload = RefreshTokenRequest(refresh_token: refreshToken)
        return try await self.request(endpoint, method: .post, body: payload)
    }
    
    func logout(accessToken: String) async throws -> AuthResponse {
        let endpoint = APIEndpoint(path: "auth/logout")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .post, headers: headers)
    }
    
    func getProfileInfo(accessToken: String) async throws -> ProfileInfoResponse {
        let endpoint = APIEndpoint(path: "profile/info")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func updateProfile(accessToken: String, request: ProfileUpdateRequest) async throws -> ProfileInfoResponse {
        let endpoint = APIEndpoint(path: "profile/update")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .patch, body: request, headers: headers)
    }

    func updatePassword(accessToken: String, oldPassword: String, newPassword: String) async throws -> AuthResponse {
        let endpoint = APIEndpoint(path: "profile/update-password")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        let payload = ProfileUpdatePasswordRequest(old_password: oldPassword, new_password: newPassword)
        return try await self.request(endpoint, method: .patch, body: payload, headers: headers)
    }
    
    func getProfileApartment(accessToken: String) async throws -> ProfileApartmentResponse {
        let endpoint = APIEndpoint(path: "profile/apartment")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func getProfileRole(accessToken: String) async throws -> ProfileRoleResponse {
        let endpoint = APIEndpoint(path: "profile/role")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func getJkInfo(accessToken: String) async throws -> JkInfoResponse {
        let endpoint = APIEndpoint(path: "profile/jk")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func searchResidentialComplexes(search: String) async throws -> ResidentialComplexListResponse {
        let endpoint = APIEndpoint(path: "applications/search")
        let payload = ResidentialComplexSearchRequest(search: search)
        return try await self.request(endpoint, method: .post, body: payload)
    }
    
    func createApplication(
        accessToken: String,
        jkId: String,
        propertyType: String,
        ownerType: String,
        apartment: String?
    ) async throws -> ApplicationCreateResponse {
        let endpoint = APIEndpoint(path: "applications/create")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        let payload = ApplicationCreateRequest(
            jk_id: jkId,
            property_type: propertyType,
            owner_type: ownerType,
            apartment: apartment
        )
        return try await self.request(endpoint, method: .post, body: payload, headers: headers)
    }
    
    func getApplications(accessToken: String) async throws -> ApplicationsListResponse {
        let endpoint = APIEndpoint(path: "applications")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    // MARK: - Events and Notifications
    
    func getEvents(accessToken: String) async throws -> EventListResponse {
        let endpoint = APIEndpoint(path: "events/events")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func getNotifications(accessToken: String) async throws -> EventListResponse {
        let endpoint = APIEndpoint(path: "events/notifications")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func getAllEvents(accessToken: String) async throws -> EventListResponse {
        let endpoint = APIEndpoint(path: "events")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    // MARK: - Reports
    
    func getReports(accessToken: String) async throws -> ReportListResponse {
        let endpoint = APIEndpoint(path: "reports")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        return try await self.request(endpoint, method: .get, headers: headers)
    }
    
    func getReportFile(accessToken: String, reportId: String) async throws -> Data {
        let endpoint = APIEndpoint(path: "reports?id=\(reportId)")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        
        guard let url = endpoint.url else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.get.rawValue
        request.allHTTPHeaderFields = headers
        request.addValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.unknown
        }
        
        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorPayload = try? jsonDecoder.decode(APIErrorPayload.self, from: data)
            throw APIError.server(statusCode: httpResponse.statusCode, message: errorPayload?.message)
        }
        
        return data
    }
    
    // MARK: - Chairman API (uses EventController via Yii2 default routing)

    func getChairmanEvents(accessToken: String, type: String? = nil) async throws -> EventListResponse {
        var path = "event/chairman-list"
        if let type = type { path += "?type=\(type)" }
        let endpoint = APIEndpoint(path: path)
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func createChairmanEvent(accessToken: String, request: CreateEventRequest) async throws -> EventActionResponse {
        let endpoint = APIEndpoint(path: "event/chairman-create")
        return try await self.request(endpoint, method: .post, body: request, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func deleteChairmanEvent(accessToken: String, id: String) async throws -> SimpleActionResponse {
        let endpoint = APIEndpoint(path: "event/chairman-delete?id=\(id)")
        return try await request(endpoint, method: .delete, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    // MARK: - Admin API

    func getAdminDashboard(accessToken: String) async throws -> AdminDashboardResponse {
        let endpoint = APIEndpoint(path: "admin-api/dashboard")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getAdminUsers(accessToken: String, role: String? = nil) async throws -> AdminUsersResponse {
        var path = "admin-api/users"
        if let role = role { path += "?role=\(role)" }
        let endpoint = APIEndpoint(path: path)
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func updateAdminUser(accessToken: String, id: String, request: AdminUpdateUserRequest) async throws -> AdminUserResponse {
        let endpoint = APIEndpoint(path: "admin-api/update-user?id=\(id)")
        return try await self.request(endpoint, method: .post, body: request, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func deleteAdminUser(accessToken: String, id: String) async throws -> SimpleActionResponse {
        let endpoint = APIEndpoint(path: "admin-api/delete-user?id=\(id)")
        return try await request(endpoint, method: .post, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getAdminJkList(accessToken: String) async throws -> AdminJkListResponse {
        let endpoint = APIEndpoint(path: "admin-api/jk-list")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getAdminEvents(accessToken: String) async throws -> AdminEventsResponse {
        let endpoint = APIEndpoint(path: "admin-api/events")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getAdminReports(accessToken: String) async throws -> AdminReportsResponse {
        let endpoint = APIEndpoint(path: "admin-api/reports")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getAdminApplications(accessToken: String, status: String? = nil) async throws -> AdminApplicationsResponse {
        var path = "admin-api/applications"
        if let status = status { path += "?status=\(status)" }
        let endpoint = APIEndpoint(path: path)
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    // MARK: - Votes

    func getVotes(accessToken: String) async throws -> VoteListResponse {
        let endpoint = APIEndpoint(path: "votes/list")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getVoteDetail(accessToken: String, id: String) async throws -> VoteActionResponse {
        let endpoint = APIEndpoint(path: "votes/view?id=\(id)")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func submitVote(accessToken: String, voteId: String, optionId: String) async throws -> VoteActionResponse {
        let endpoint = APIEndpoint(path: "votes/submit")
        let payload = VoteSubmitRequest(vote_id: voteId, option_id: optionId)
        return try await request(endpoint, method: .post, body: payload, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func createVote(accessToken: String, request: CreateVoteRequest) async throws -> VoteActionResponse {
        let endpoint = APIEndpoint(path: "votes/create")
        return try await self.request(endpoint, method: .post, body: request, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func closeVote(accessToken: String, id: String) async throws -> VoteActionResponse {
        let endpoint = APIEndpoint(path: "votes/close?id=\(id)")
        return try await request(endpoint, method: .post, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func deleteVote(accessToken: String, id: String) async throws -> SimpleActionResponse {
        let endpoint = APIEndpoint(path: "votes/delete?id=\(id)")
        return try await request(endpoint, method: .delete, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getVoteResults(accessToken: String, id: String) async throws -> VoteActionResponse {
        let endpoint = APIEndpoint(path: "votes/results?id=\(id)")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getAdminVotes(accessToken: String) async throws -> AdminVoteListResponse {
        let endpoint = APIEndpoint(path: "admin-api/votes")
        return try await request(endpoint, headers: ["Authorization": "Bearer \(accessToken)"])
    }

    // MARK: - Chat

    func sendChatMessage(accessToken: String, message: String, history: [ChatHistoryItem]) async throws -> ChatMessageResponse {
        let endpoint = APIEndpoint(path: "chat/message")
        let headers = ["Authorization": "Bearer \(accessToken)"]
        let payload = ChatHistoryRequest(message: message, history: history)
        return try await self.request(endpoint, method: .post, body: payload, headers: headers)
    }

    // MARK: - Workers

    func getWorkers(accessToken: String, specialization: String? = nil, isAvailable: Bool? = nil) async throws -> WorkerListResponse {
        var path = "workers"
        var query: [String] = []
        if let s = specialization { query.append("specialization=\(s)") }
        if let a = isAvailable { query.append("is_available=\(a)") }
        if !query.isEmpty { path += "?" + query.joined(separator: "&") }
        return try await request(APIEndpoint(path: path),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getWorker(id: String, accessToken: String) async throws -> WorkerResponse {
        return try await request(APIEndpoint(path: "workers/\(id)"),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getWorkerProfile(accessToken: String) async throws -> WorkerResponse {
        return try await request(APIEndpoint(path: "workers/profile"),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func registerAsWorker(specializations: [String], accessToken: String) async throws -> WorkerResponse {
        let body = RegisterWorkerRequestBody(specializations: specializations, is_available: true, radius_km: 10)
        return try await request(APIEndpoint(path: "workers/register"),
                                 method: .post, body: body,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func toggleWorkerAvailability(isAvailable: Bool, accessToken: String) async throws -> WorkerResponse {
        let body = ToggleAvailabilityBody(is_available: isAvailable)
        return try await request(APIEndpoint(path: "workers/availability"),
                                 method: .put, body: body,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getWorkerRequests(accessToken: String, status: String? = nil) async throws -> WorkerRequestListResponse {
        var path = "worker-requests"
        if let s = status { path += "?status=\(s)" }
        return try await request(APIEndpoint(path: path),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func createWorkerRequest(workerId: String, type: String, description: String?, address: String?, accessToken: String) async throws -> WorkerRequestResponse {
        let body = CreateWorkerRequestBody(worker_id: workerId, type: type, description: description, address: address)
        return try await request(APIEndpoint(path: "worker-requests"),
                                 method: .post, body: body,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func acceptWorkerRequest(id: String, accessToken: String) async throws -> WorkerRequestResponse {
        return try await request(APIEndpoint(path: "worker-requests/\(id)/accept"),
                                 method: .put,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func updateWorkerRequestStatus(id: String, status: String, accessToken: String) async throws -> WorkerRequestResponse {
        let body = UpdateWorkerRequestStatusBody(status: status)
        return try await request(APIEndpoint(path: "worker-requests/\(id)/status"),
                                 method: .put, body: body,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func cancelWorkerRequest(id: String, accessToken: String) async throws -> WorkerRequestResponse {
        return try await request(APIEndpoint(path: "worker-requests/\(id)/cancel"),
                                 method: .put,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func reviewWorkerRequest(id: String, rating: Int, text: String?, accessToken: String) async throws -> WorkerRequestResponse {
        let body = ReviewWorkerRequestBody(rating: rating, text: text)
        return try await request(APIEndpoint(path: "worker-requests/\(id)/review"),
                                 method: .post, body: body,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getWorkerUpdates(requestId: String, accessToken: String) async throws -> WorkerUpdateListResponse {
        return try await request(APIEndpoint(path: "worker-requests/\(requestId)/updates"),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func postWorkerUpdate(requestId: String, message: String, accessToken: String) async throws -> WorkerUpdateResponse {
        let body = WorkerUpdateMessageBody(message: message)
        return try await request(APIEndpoint(path: "worker-requests/\(requestId)/updates"),
                                 method: .post, body: body,
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    // MARK: - Issues

    func getIssues(accessToken: String, status: String? = nil, category: String? = nil) async throws -> IssueListResponse {
        var path = "issues"
        var query: [String] = []
        if let s = status   { query.append("status=\(s)") }
        if let c = category { query.append("category=\(c)") }
        if !query.isEmpty { path += "?" + query.joined(separator: "&") }
        return try await request(APIEndpoint(path: path),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func getIssue(id: String, accessToken: String) async throws -> IssueResponse {
        return try await request(APIEndpoint(path: "issues/\(id)"),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func updateIssueStatus(id: String, status: String, accessToken: String) async throws -> IssueResponse {
        struct Body: Encodable { let status: String }
        return try await request(
            APIEndpoint(path: "issues/\(id)"),
            method: .patch,
            body: Body(status: status),
            headers: ["Authorization": "Bearer \(accessToken)"]
        )
    }

    struct IssueVideoUpload {
        let data: Data
        let filename: String
        let mimeType: String
    }

    func createIssue(
        title: String,
        description: String?,
        category: String,
        priority: String,
        address: String?,
        photos: [Data],
        videos: [IssueVideoUpload] = [],
        accessToken: String
    ) async throws -> IssueResponse {
        let endpoint = APIEndpoint(path: "issues")
        guard let url = endpoint.url else { throw APIError.invalidURL }

        let boundary = "----JKBoundary\(UUID().uuidString)"
        var body = Data()

        func appendField(_ name: String, _ value: String) {
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".utf8))
            body.append(Data("\(value)\r\n".utf8))
        }

        appendField("title", title)
        appendField("category", category)
        appendField("priority", priority)
        if let d = description, !d.isEmpty { appendField("description", d) }
        if let a = address,     !a.isEmpty { appendField("address", a) }

        let limitedPhotos = Array(photos.prefix(10))
        for (i, photoData) in limitedPhotos.enumerated() {
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"files[]\"; filename=\"photo\(i).jpg\"\r\n".utf8))
            body.append(Data("Content-Type: image/jpeg\r\n\r\n".utf8))
            body.append(photoData)
            body.append(Data("\r\n".utf8))
        }

        let limitedVideos = Array(videos.prefix(2))
        for (i, video) in limitedVideos.enumerated() {
            let safeName = video.filename.isEmpty ? "video\(i).mp4" : video.filename
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"videos[]\"; filename=\"\(safeName)\"\r\n".utf8))
            body.append(Data("Content-Type: \(video.mimeType)\r\n\r\n".utf8))
            body.append(video.data)
            body.append(Data("\r\n".utf8))
        }
        body.append(Data("--\(boundary)--\r\n".utf8))

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = HTTPMethod.post.rawValue
        urlRequest.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = body

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            if let urlError = error as? URLError { throw APIError.network(urlError) }
            throw APIError.unknown
        }

        guard let http = response as? HTTPURLResponse else { throw APIError.unknown }

        guard (200..<300).contains(http.statusCode) else {
            let errorPayload = try? jsonDecoder.decode(APIErrorPayload.self, from: data)
            throw APIError.server(statusCode: http.statusCode, message: errorPayload?.message)
        }

        do {
            return try jsonDecoder.decode(IssueResponse.self, from: data)
        } catch let decodingError as DecodingError {
            throw APIError.decoding(decodingError)
        } catch {
            throw APIError.unknown
        }
    }

    // MARK: - Chairman API: Issues

    func getChairmanIssues(
        accessToken: String,
        status: String? = nil,
        category: String? = nil,
        priority: String? = nil
    ) async throws -> IssueListResponse {
        var path = "chairman-api/issues"
        var query: [String] = []
        if let s = status   { query.append("status=\(s)") }
        if let c = category { query.append("category=\(c)") }
        if let p = priority { query.append("priority=\(p)") }
        if !query.isEmpty { path += "?" + query.joined(separator: "&") }
        return try await request(APIEndpoint(path: path),
                                 headers: ["Authorization": "Bearer \(accessToken)"])
    }

    func updateChairmanIssueStatus(id: String, status: String, accessToken: String) async throws -> IssueResponse {
        struct Body: Encodable { let status: String }
        return try await request(
            APIEndpoint(path: "chairman-api/issues/\(id)/status"),
            method: .post,
            body: Body(status: status),
            headers: ["Authorization": "Bearer \(accessToken)"]
        )
    }
}

