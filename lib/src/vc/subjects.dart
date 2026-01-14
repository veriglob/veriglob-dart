/// Credential type constants.
const String credentialTypeIdentity = 'IdentityCredential';
const String credentialTypeEducation = 'EducationCredential';
const String credentialTypeEmployment = 'EmploymentCredential';
const String credentialTypeMembership = 'MembershipCredential';

/// Interface for all credential subjects.
abstract class CredentialSubject {
  String get id;
  String get credentialType;
  Map<String, dynamic> toJson();
}

/// KYC/identity verification credential subject.
class IdentitySubject implements CredentialSubject {
  @override
  final String id;
  final String givenName;
  final String familyName;
  final String dateOfBirth;
  final String? nationality;
  final String? documentType;
  final String? documentId;
  final String? placeOfBirth;
  final String? gender;
  final String? address;
  final String? verifiedAt;
  final String? verifiedLevel;

  IdentitySubject({
    required this.id,
    required this.givenName,
    required this.familyName,
    required this.dateOfBirth,
    this.nationality,
    this.documentType,
    this.documentId,
    this.placeOfBirth,
    this.gender,
    this.address,
    this.verifiedAt,
    this.verifiedLevel,
  });

  @override
  String get credentialType => credentialTypeIdentity;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'givenName': givenName,
        'familyName': familyName,
        'dateOfBirth': dateOfBirth,
        if (nationality != null) 'nationality': nationality,
        if (documentType != null) 'documentType': documentType,
        if (documentId != null) 'documentId': documentId,
        if (placeOfBirth != null) 'placeOfBirth': placeOfBirth,
        if (gender != null) 'gender': gender,
        if (address != null) 'address': address,
        if (verifiedAt != null) 'verifiedAt': verifiedAt,
        if (verifiedLevel != null) 'verifiedLevel': verifiedLevel,
      };

  factory IdentitySubject.fromJson(Map<String, dynamic> json) => IdentitySubject(
        id: json['id'] as String,
        givenName: json['givenName'] as String,
        familyName: json['familyName'] as String,
        dateOfBirth: json['dateOfBirth'] as String,
        nationality: json['nationality'] as String?,
        documentType: json['documentType'] as String?,
        documentId: json['documentId'] as String?,
        placeOfBirth: json['placeOfBirth'] as String?,
        gender: json['gender'] as String?,
        address: json['address'] as String?,
        verifiedAt: json['verifiedAt'] as String?,
        verifiedLevel: json['verifiedLevel'] as String?,
      );
}

/// Educational credential subject.
class EducationSubject implements CredentialSubject {
  @override
  final String id;
  final String institutionName;
  final String? institutionDid;
  final String? degree;
  final String? fieldOfStudy;
  final String? graduationDate;
  final String? certificateName;
  final String? courseName;
  final String? completionDate;
  final String? grade;
  final int? creditsEarned;

  EducationSubject({
    required this.id,
    required this.institutionName,
    this.institutionDid,
    this.degree,
    this.fieldOfStudy,
    this.graduationDate,
    this.certificateName,
    this.courseName,
    this.completionDate,
    this.grade,
    this.creditsEarned,
  });

  @override
  String get credentialType => credentialTypeEducation;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'institutionName': institutionName,
        if (institutionDid != null) 'institutionDid': institutionDid,
        if (degree != null) 'degree': degree,
        if (fieldOfStudy != null) 'fieldOfStudy': fieldOfStudy,
        if (graduationDate != null) 'graduationDate': graduationDate,
        if (certificateName != null) 'certificateName': certificateName,
        if (courseName != null) 'courseName': courseName,
        if (completionDate != null) 'completionDate': completionDate,
        if (grade != null) 'grade': grade,
        if (creditsEarned != null) 'creditsEarned': creditsEarned,
      };

  factory EducationSubject.fromJson(Map<String, dynamic> json) => EducationSubject(
        id: json['id'] as String,
        institutionName: json['institutionName'] as String,
        institutionDid: json['institutionDid'] as String?,
        degree: json['degree'] as String?,
        fieldOfStudy: json['fieldOfStudy'] as String?,
        graduationDate: json['graduationDate'] as String?,
        certificateName: json['certificateName'] as String?,
        courseName: json['courseName'] as String?,
        completionDate: json['completionDate'] as String?,
        grade: json['grade'] as String?,
        creditsEarned: json['creditsEarned'] as int?,
      );
}

/// Employment credential subject.
class EmploymentSubject implements CredentialSubject {
  @override
  final String id;
  final String employerName;
  final String? employerDid;
  final String jobTitle;
  final String? department;
  final String startDate;
  final String? endDate;
  final String? employmentType;
  final String? workLocation;
  final bool currentEmployee;

  EmploymentSubject({
    required this.id,
    required this.employerName,
    required this.jobTitle,
    required this.startDate,
    required this.currentEmployee,
    this.employerDid,
    this.department,
    this.endDate,
    this.employmentType,
    this.workLocation,
  });

  @override
  String get credentialType => credentialTypeEmployment;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'employerName': employerName,
        'jobTitle': jobTitle,
        'startDate': startDate,
        'currentEmployee': currentEmployee,
        if (employerDid != null) 'employerDid': employerDid,
        if (department != null) 'department': department,
        if (endDate != null) 'endDate': endDate,
        if (employmentType != null) 'employmentType': employmentType,
        if (workLocation != null) 'workLocation': workLocation,
      };

  factory EmploymentSubject.fromJson(Map<String, dynamic> json) => EmploymentSubject(
        id: json['id'] as String,
        employerName: json['employerName'] as String,
        jobTitle: json['jobTitle'] as String,
        startDate: json['startDate'] as String,
        currentEmployee: json['currentEmployee'] as bool,
        employerDid: json['employerDid'] as String?,
        department: json['department'] as String?,
        endDate: json['endDate'] as String?,
        employmentType: json['employmentType'] as String?,
        workLocation: json['workLocation'] as String?,
      );
}

/// Organization membership credential subject.
class MembershipSubject implements CredentialSubject {
  @override
  final String id;
  final String organizationName;
  final String? organizationDid;
  final String? membershipId;
  final String? membershipType;
  final String? role;
  final List<String>? roles;
  final String? accessLevel;
  final String startDate;
  final String? expirationDate;
  final bool activeMember;

  MembershipSubject({
    required this.id,
    required this.organizationName,
    required this.startDate,
    required this.activeMember,
    this.organizationDid,
    this.membershipId,
    this.membershipType,
    this.role,
    this.roles,
    this.accessLevel,
    this.expirationDate,
  });

  @override
  String get credentialType => credentialTypeMembership;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'organizationName': organizationName,
        'startDate': startDate,
        'activeMember': activeMember,
        if (organizationDid != null) 'organizationDid': organizationDid,
        if (membershipId != null) 'membershipId': membershipId,
        if (membershipType != null) 'membershipType': membershipType,
        if (role != null) 'role': role,
        if (roles != null) 'roles': roles,
        if (accessLevel != null) 'accessLevel': accessLevel,
        if (expirationDate != null) 'expirationDate': expirationDate,
      };

  factory MembershipSubject.fromJson(Map<String, dynamic> json) => MembershipSubject(
        id: json['id'] as String,
        organizationName: json['organizationName'] as String,
        startDate: json['startDate'] as String,
        activeMember: json['activeMember'] as bool,
        organizationDid: json['organizationDid'] as String?,
        membershipId: json['membershipId'] as String?,
        membershipType: json['membershipType'] as String?,
        role: json['role'] as String?,
        roles: (json['roles'] as List?)?.cast<String>(),
        accessLevel: json['accessLevel'] as String?,
        expirationDate: json['expirationDate'] as String?,
      );
}
