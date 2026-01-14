import 'package:flutter/material.dart';

import '../verification/verification_request.dart';

/// A bottom sheet widget for presenting credentials after scanning a verification request.
class CredentialPresentationSheet extends StatefulWidget {
  /// The verification request that was scanned.
  final VerificationRequest request;

  /// List of available credentials to choose from.
  final List<CredentialInfo> availableCredentials;

  /// Callback when credentials are selected and user wants to present them.
  final void Function(List<CredentialInfo> selectedCredentials) onPresent;

  /// Callback when user cancels the presentation.
  final VoidCallback? onCancel;

  const CredentialPresentationSheet({
    super.key,
    required this.request,
    required this.availableCredentials,
    required this.onPresent,
    this.onCancel,
  });

  /// Shows the credential presentation sheet as a modal bottom sheet.
  static Future<void> show({
    required BuildContext context,
    required VerificationRequest request,
    required List<CredentialInfo> availableCredentials,
    required void Function(List<CredentialInfo> selectedCredentials) onPresent,
    VoidCallback? onCancel,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CredentialPresentationSheet(
        request: request,
        availableCredentials: availableCredentials,
        onPresent: onPresent,
        onCancel: onCancel,
      ),
    );
  }

  @override
  State<CredentialPresentationSheet> createState() =>
      _CredentialPresentationSheetState();
}

class _CredentialPresentationSheetState
    extends State<CredentialPresentationSheet> {
  final Set<String> _selectedCredentialIds = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Auto-select matching credentials
    for (final cred in widget.availableCredentials) {
      if (_credentialMatchesRequest(cred)) {
        _selectedCredentialIds.add(cred.id);
      }
    }
  }

  bool _credentialMatchesRequest(CredentialInfo credential) {
    if (widget.request.acceptedCredentialTypes == null) return true;
    return widget.request.acceptedCredentialTypes!.contains(credential.type);
  }

  void _toggleCredential(String id) {
    setState(() {
      if (_selectedCredentialIds.contains(id)) {
        _selectedCredentialIds.remove(id);
      } else {
        _selectedCredentialIds.add(id);
      }
    });
  }

  Future<void> _handlePresent() async {
    if (_selectedCredentialIds.isEmpty) return;

    setState(() => _isLoading = true);

    final selectedCredentials = widget.availableCredentials
        .where((c) => _selectedCredentialIds.contains(c.id))
        .toList();

    widget.onPresent(selectedCredentials);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.verified_user,
                        color: Colors.blue[600],
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.request.verifierName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'wants to verify your credentials',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Requested claims
          if (widget.request.claimDemands.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.grey[50],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Requested Information',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: widget.request.claimDemands.map((claim) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: claim.required
                              ? Colors.blue[100]
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _formatClaimKey(claim.claimKey),
                          style: TextStyle(
                            fontSize: 12,
                            color: claim.required
                                ? Colors.blue[800]
                                : Colors.grey[700],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

          // Credentials list
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: widget.availableCredentials.length,
              itemBuilder: (context, index) {
                final credential = widget.availableCredentials[index];
                final isSelected = _selectedCredentialIds.contains(
                  credential.id,
                );
                final matches = _credentialMatchesRequest(credential);

                return _buildCredentialTile(credential, isSelected, matches);
              },
            ),
          ),

          // Action buttons
          Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            widget.onCancel?.call();
                            Navigator.of(context).pop();
                          },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _selectedCredentialIds.isEmpty || _isLoading
                        ? null
                        : _handlePresent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : Text(
                            'Present ${_selectedCredentialIds.length} Credential(s)',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialTile(
    CredentialInfo credential,
    bool isSelected,
    bool matches,
  ) {
    return Opacity(
      opacity: matches ? 1.0 : 0.5,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _getCredentialColor(credential.type).withValues(alpha: .1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getCredentialIcon(credential.type),
            color: _getCredentialColor(credential.type),
          ),
        ),
        title: Text(
          credential.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${credential.issuerName} • ${_formatDate(credential.issuedAt)}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: Checkbox(
          value: isSelected,
          onChanged: matches ? (_) => _toggleCredential(credential.id) : null,
          activeColor: Colors.blue[600],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        onTap: matches ? () => _toggleCredential(credential.id) : null,
      ),
    );
  }

  Color _getCredentialColor(String type) {
    switch (type.toLowerCase()) {
      case 'identitycredential':
        return Colors.blue;
      case 'educationcredential':
        return Colors.purple;
      case 'employmentcredential':
        return Colors.green;
      case 'membershipcredential':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getCredentialIcon(String type) {
    switch (type.toLowerCase()) {
      case 'identitycredential':
        return Icons.person;
      case 'educationcredential':
        return Icons.school;
      case 'employmentcredential':
        return Icons.work;
      case 'membershipcredential':
        return Icons.card_membership;
      default:
        return Icons.article;
    }
  }

  String _formatClaimKey(String key) {
    return key
        .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m.group(1)}')
        .trim()
        .split(' ')
        .map(
          (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
        )
        .join(' ');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

/// Information about a credential for display in the presentation sheet.
class CredentialInfo {
  final String id;
  final String name;
  final String type;
  final String issuerName;
  final String issuerDid;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final Map<String, dynamic> claims;
  final String token;

  CredentialInfo({
    required this.id,
    required this.name,
    required this.type,
    required this.issuerName,
    required this.issuerDid,
    required this.issuedAt,
    this.expiresAt,
    required this.claims,
    required this.token,
  });
}
