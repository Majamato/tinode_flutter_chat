// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'former_member.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Who [userId], the sender of a group's message who is no longer in it, is:
/// a group tells neither who left it nor that someone deleted their account.
/// Asked once per session; without an answer it stays null and is asked
/// again on the next connect.

@ProviderFor(formerMember)
final formerMemberProvider = FormerMemberFamily._();

/// Who [userId], the sender of a group's message who is no longer in it, is:
/// a group tells neither who left it nor that someone deleted their account.
/// Asked once per session; without an answer it stays null and is asked
/// again on the next connect.

final class FormerMemberProvider
    extends
        $FunctionalProvider<
          AsyncValue<FormerMember?>,
          FormerMember?,
          FutureOr<FormerMember?>
        >
    with $FutureModifier<FormerMember?>, $FutureProvider<FormerMember?> {
  /// Who [userId], the sender of a group's message who is no longer in it, is:
  /// a group tells neither who left it nor that someone deleted their account.
  /// Asked once per session; without an answer it stays null and is asked
  /// again on the next connect.
  FormerMemberProvider._({
    required FormerMemberFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'formerMemberProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$formerMemberHash();

  @override
  String toString() {
    return r'formerMemberProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FormerMember?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FormerMember?> create(Ref ref) {
    final argument = this.argument as String;
    return formerMember(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FormerMemberProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$formerMemberHash() => r'45fc5a1f179f1dbb10fd9b784dd7ae4903f35732';

/// Who [userId], the sender of a group's message who is no longer in it, is:
/// a group tells neither who left it nor that someone deleted their account.
/// Asked once per session; without an answer it stays null and is asked
/// again on the next connect.

final class FormerMemberFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FormerMember?>, String> {
  FormerMemberFamily._()
    : super(
        retry: null,
        name: r'formerMemberProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Who [userId], the sender of a group's message who is no longer in it, is:
  /// a group tells neither who left it nor that someone deleted their account.
  /// Asked once per session; without an answer it stays null and is asked
  /// again on the next connect.

  FormerMemberProvider call(String userId) =>
      FormerMemberProvider._(argument: userId, from: this);

  @override
  String toString() => r'formerMemberProvider';
}
