import Foundation
import SwiftData

enum UserRole: String, CaseIterable, Identifiable {
    case superAdmin = "super_admin"
    case manager = "manager"
    case member = "member"

    var id: Self { self }

    var displayName: String {
        switch self {
        case .superAdmin: return "Super Admin"
        case .manager: return "Manager"
        case .member: return "Member"
        }
    }
}

@Model
final class AppUser {
    var fullName: String
    var email: String
    var passwordHash: String
    var passwordSalt: String
    var roleRaw: String
    var createdAt: Date

    var role: UserRole {
        get { UserRole(rawValue: roleRaw) ?? .member }
        set { roleRaw = newValue.rawValue }
    }

    init(
        fullName: String,
        email: String,
        password: String,
        role: UserRole,
        createdAt: Date = .now
    ) {
        let salt = PasswordHasher.makeSalt()
        self.fullName = fullName
        self.email = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.passwordSalt = salt
        self.passwordHash = PasswordHasher.hash(password: password, salt: salt)
        self.roleRaw = role.rawValue
        self.createdAt = createdAt
    }

    func verify(password: String) -> Bool {
        PasswordHasher.hash(password: password, salt: passwordSalt) == passwordHash
    }
}
