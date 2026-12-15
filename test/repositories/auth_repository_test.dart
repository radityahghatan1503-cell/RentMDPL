import 'package:flutter_test/flutter_test.dart';
import 'package:rent_mdpl_main/core/database/database_constants.dart';
import 'package:rent_mdpl_main/repositories/auth_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_auth_repository.dart';

import 'fake_local_database.dart';

void main() {
  group('SqfliteAuthRepository (dengan FakeLocalDatabase)', () {
    late FakeLocalDatabase db;
    late AuthRepository repository;

    setUp(() {
      db = FakeLocalDatabase();
      repository = SqfliteAuthRepository(database: db);
    });

    test('register menyimpan user baru tanpa mengembalikan passwordHash', () async {
      final user = await repository.register(
        fullName: 'Yardan Ezra',
        email: 'Yardan@Example.com ',
        phone: '08123456789',
        password: 'rahasia123',
        address: 'Banyuwangi',
      );

      expect(user.id, isNotNull);
      expect(user.email, 'yardan@example.com');
      expect(user.passwordHash, isNull);
      expect(user.role, UserRoles.customer);
    });

    test('register menolak email duplikat dan password pendek', () async {
      await repository.register(
        fullName: 'Yardan',
        email: 'yardan@example.com',
        phone: '08123456789',
        password: 'rahasia123',
      );

      expect(
        () => repository.register(
          fullName: 'Yardan 2',
          email: 'yardan@example.com',
          phone: '08123456789',
          password: 'rahasia123',
        ),
        throwsStateError,
      );

      expect(
        () => repository.register(
          fullName: 'Pendek',
          email: 'short@example.com',
          phone: '08123',
          password: '123',
        ),
        throwsArgumentError,
      );
    });

    test('login berhasil dengan password benar dan gagal jika salah', () async {
      await repository.register(
        fullName: 'Yardan',
        email: 'yardan@example.com',
        phone: '08123456789',
        password: 'rahasia123',
      );

      final loggedIn = await repository.login(
        email: 'yardan@example.com',
        password: 'rahasia123',
      );
      expect(loggedIn, isNotNull);
      expect(loggedIn!.fullName, 'Yardan');
      expect(loggedIn.passwordHash, isNull);

      final wrongPassword = await repository.login(
        email: 'yardan@example.com',
        password: 'salah',
      );
      expect(wrongPassword, isNull);
    });

    test('updateProfile dan changePassword memperbarui data pengguna', () async {
      final user = await repository.register(
        fullName: 'Yardan',
        email: 'yardan@example.com',
        phone: '08123456789',
        password: 'rahasia123',
      );

      final updated = await repository.updateProfile(
        user.copyWith(fullName: 'Yardan Maulana', address: 'Genteng'),
      );
      expect(updated, isTrue);

      final fetched = await repository.getUserById(user.id!);
      expect(fetched?.fullName, 'Yardan Maulana');
      expect(fetched?.address, 'Genteng');

      final wrongOld = await repository.changePassword(
        userId: user.id!,
        oldPassword: 'salah',
        newPassword: 'passwordBaru1',
      );
      expect(wrongOld, isFalse);

      final changed = await repository.changePassword(
        userId: user.id!,
        oldPassword: 'rahasia123',
        newPassword: 'passwordBaru1',
      );
      expect(changed, isTrue);
      expect(
        await repository.login(
          email: 'yardan@example.com',
          password: 'passwordBaru1',
        ),
        isNotNull,
      );
    });
  });

  group('FakeAuthRepository', () {
    test('login akun seed default dan register user baru berfungsi', () async {
      final fake = FakeAuthRepository();
      final demo = await fake.login(
        email: 'pendaki@rentmdpl.id',
        password: 'password123',
      );
      expect(demo, isNotNull);

      final created = await fake.register(
        fullName: 'Anggota Tim',
        email: 'tim@rentmdpl.id',
        phone: '08999',
        password: 'secret123',
      );
      expect(created.id, greaterThan(1));
    });
  });
}
