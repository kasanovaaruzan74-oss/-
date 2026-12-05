import 'models.dart';

abstract interface class DeanFlowRepository {
  bool get isDemo;

  Future<UserSession?> restoreSession();
  Future<UserSession> signIn(String email, String password);
  Future<void> signOut();

  Future<DocumentLookups> getLookups();
  Future<List<DeanDocument>> listDocuments();
  Future<DeanDocument> getDocument(int id);
  Future<DeanDocument> createDocument(DocumentDraft draft);
  Future<DeanDocument> updateDocument(int id, DocumentDraft draft);
  Future<void> deleteDocument(int id);
}
