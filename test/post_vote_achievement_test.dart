import 'package:flutter_test/flutter_test.dart';
import 'package:groundtruth/models/post_model.dart';
import 'package:groundtruth/providers/app_state.dart';
import 'package:groundtruth/utils/geofence_math.dart';
import 'package:shared_preferences/shared_preferences.dart';

PostModel _makeTestPost({
  required String id,
  required String eventId,
  required String title,
  required GeoPoint location,
  int userVote = 0,
}) {
  return PostModel(
    id: id,
    eventId: eventId,
    title: title,
    authorId: 'other_author_1',
    authorName: 'Other Reporter',
    authorAvatar: '',
    authorTrustScore: 85,
    type: PostType.text,
    content: 'Eyewitness update at $id',
    createdAt: DateTime.now(),
    location: location,
    locationDisplayName: 'Verified Location',
    distanceFromEpicenterMeters: 0,
    userVote: userVote,
    verification: VerificationDetails(
      isGpsVerified: true,
      gpsAccuracyMeters: 3.5,
      isDeviceIntegrityVerified: true,
      deviceIntegrityProvider: 'Apple App Attest',
      isNetworkVerified: true,
      networkSignals: 'Cell Tower',
      mockLocationPassed: true,
      rootJailbreakPassed: true,
      confidenceScore: 99.0,
      verificationHash: 'hash_$id',
      verifiedAt: DateTime.now(),
    ),
  );
}

void main() {
  group('Post voting achievement & XP deduplication', () {
    test('Upvoting and downvoting the same post awards XP and verification count only once', () async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState(autoLoadRemote: false);

      final event = appState.events.first;
      final insideLocation = event.center;
      final post1 = _makeTestPost(
        id: 'post_vote_xp_1',
        eventId: event.id,
        title: event.tagName,
        location: insideLocation,
      );
      final post2 = _makeTestPost(
        id: 'post_vote_xp_2',
        eventId: event.id,
        title: event.tagName,
        location: insideLocation,
      );

      appState.addPostDirectly(event.id, post1);
      appState.addPostDirectly(event.id, post2);

      final initialXp = appState.currentUser.xp;
      final initialVerifications = appState.currentUser.verificationsDone;

      // 1. First upvote on post1 -> awards +20 XP and +1 verification
      final res1 = appState.votePost(
        eventId: event.id,
        postId: post1.id,
        direction: 1,
        userLocation: insideLocation,
      );
      expect(res1.allowed, isTrue);
      expect(res1.userVote, equals(1));
      expect(appState.currentUser.xp, equals(initialXp + 20));
      expect(appState.currentUser.verificationsDone, equals(initialVerifications + 1));

      // 2. Switch to downvote on post1 -> should NOT award more XP or verifications
      final res2 = appState.votePost(
        eventId: event.id,
        postId: post1.id,
        direction: -1,
        userLocation: insideLocation,
      );
      expect(res2.allowed, isTrue);
      expect(res2.userVote, equals(-1));
      expect(appState.currentUser.xp, equals(initialXp + 20));
      expect(appState.currentUser.verificationsDone, equals(initialVerifications + 1));

      // 3. Switch back to upvote on post1 -> should NOT award more XP or verifications
      final res3 = appState.votePost(
        eventId: event.id,
        postId: post1.id,
        direction: 1,
        userLocation: insideLocation,
      );
      expect(res3.allowed, isTrue);
      expect(res3.userVote, equals(1));
      expect(appState.currentUser.xp, equals(initialXp + 20));
      expect(appState.currentUser.verificationsDone, equals(initialVerifications + 1));

      // 4. Toggle off upvote on post1 -> should NOT award more XP or verifications
      final res4 = appState.votePost(
        eventId: event.id,
        postId: post1.id,
        direction: 1,
        userLocation: insideLocation,
      );
      expect(res4.allowed, isTrue);
      expect(res4.isRemoved, isTrue);
      expect(res4.userVote, equals(0));
      expect(appState.currentUser.xp, equals(initialXp + 20));
      expect(appState.currentUser.verificationsDone, equals(initialVerifications + 1));

      // 5. Re-vote (downvote) on post1 after undo -> should NOT award more XP or verifications
      final res5 = appState.votePost(
        eventId: event.id,
        postId: post1.id,
        direction: -1,
        userLocation: insideLocation,
      );
      expect(res5.allowed, isTrue);
      expect(res5.userVote, equals(-1));
      expect(appState.currentUser.xp, equals(initialXp + 20));
      expect(appState.currentUser.verificationsDone, equals(initialVerifications + 1));

      // 6. Voting on a different post (post2) -> SHOULD award +20 XP and +1 verification
      final res6 = appState.votePost(
        eventId: event.id,
        postId: post2.id,
        direction: 1,
        userLocation: insideLocation,
      );
      expect(res6.allowed, isTrue);
      expect(appState.currentUser.xp, equals(initialXp + 40));
      expect(appState.currentUser.verificationsDone, equals(initialVerifications + 2));
    });

    test('Persisted rewarded post IDs prevent duplicate XP across app restarts', () async {
      SharedPreferences.setMockInitialValues({});
      final appState1 = AppState(autoLoadRemote: false);
      final event = appState1.events.first;
      final insideLocation = event.center;
      final post = _makeTestPost(
        id: 'post_vote_persist_1',
        eventId: event.id,
        title: event.tagName,
        location: insideLocation,
      );
      appState1.addPostDirectly(event.id, post);

      final initialXp = appState1.currentUser.xp;

      // Vote and then undo vote in first session
      appState1.votePost(
        eventId: event.id,
        postId: post.id,
        direction: 1,
        userLocation: insideLocation,
      );
      expect(appState1.currentUser.xp, equals(initialXp + 20));

      appState1.votePost(
        eventId: event.id,
        postId: post.id,
        direction: 1,
        userLocation: insideLocation,
      );
      expect(appState1.currentUser.xp, equals(initialXp + 20));

      // Wait briefly for SharedPreferences async writes
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Simulate new session
      final appState2 = AppState(autoLoadRemote: false);
      await appState2.loadPersistedSession();
      appState2.addPostDirectly(event.id, _makeTestPost(
        id: 'post_vote_persist_1',
        eventId: event.id,
        title: event.tagName,
        location: insideLocation,
      ));

      final xpBefore = appState2.currentUser.xp;
      appState2.votePost(
        eventId: event.id,
        postId: post.id,
        direction: -1,
        userLocation: insideLocation,
      );
      expect(appState2.currentUser.xp, equals(xpBefore));
    });
  });
}
