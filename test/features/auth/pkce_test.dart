import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fasse_front/features/auth/pkce.dart';
import 'package:flutter_test/flutter_test.dart';

/// docs/specs/authentication/design.md「4. PKCE」
void main() {
  final urlSafe = RegExp(r'^[A-Za-z0-9\-_]+$');

  test('code_verifierは43〜128文字のURLセーフな文字列', () {
    final pair = PkcePair.generate();

    expect(pair.codeVerifier.length, inInclusiveRange(43, 128));
    expect(pair.codeVerifier, matches(urlSafe));
  });

  test('code_challengeはcode_verifierのSHA-256をBase64URL(パディングなし)にした値', () {
    final pair = PkcePair.generate();

    final expected = base64UrlEncode(
      sha256.convert(ascii.encode(pair.codeVerifier)).bytes,
    ).replaceAll('=', '');
    expect(pair.codeChallenge, expected);
    expect(pair.codeChallenge, isNot(contains('=')));
  });

  test('生成するたびに異なる値になる', () {
    expect(
      PkcePair.generate().codeVerifier,
      isNot(PkcePair.generate().codeVerifier),
    );
    expect(generateOAuthState(), isNot(generateOAuthState()));
  });

  test('stateはURLセーフな文字列', () {
    expect(generateOAuthState(), matches(urlSafe));
  });
}
