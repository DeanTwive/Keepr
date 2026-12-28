// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UserProfilesTable extends UserProfiles
    with TableInfo<$UserProfilesTable, UserProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PHP'),
  );
  static const VerificationMeta _defaultCycleMeta = const VerificationMeta(
    'defaultCycle',
  );
  @override
  late final GeneratedColumn<String> defaultCycle = GeneratedColumn<String>(
    'default_cycle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('monthly'),
  );
  static const VerificationMeta _cycleBudgetCentsMeta = const VerificationMeta(
    'cycleBudgetCents',
  );
  @override
  late final GeneratedColumn<int> cycleBudgetCents = GeneratedColumn<int>(
    'cycle_budget_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _weekStartDayMeta = const VerificationMeta(
    'weekStartDay',
  );
  @override
  late final GeneratedColumn<int> weekStartDay = GeneratedColumn<int>(
    'week_start_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _paydayDayOfMonthMeta = const VerificationMeta(
    'paydayDayOfMonth',
  );
  @override
  late final GeneratedColumn<int> paydayDayOfMonth = GeneratedColumn<int>(
    'payday_day_of_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _incomeScheduleTypeMeta =
      const VerificationMeta('incomeScheduleType');
  @override
  late final GeneratedColumn<String> incomeScheduleType =
      GeneratedColumn<String>(
        'income_schedule_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('monthly'),
      );
  static const VerificationMeta _incomeScheduleDaysMeta =
      const VerificationMeta('incomeScheduleDays');
  @override
  late final GeneratedColumn<String> incomeScheduleDays =
      GeneratedColumn<String>(
        'income_schedule_days',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('1'),
      );
  static const VerificationMeta _hideBalancesMeta = const VerificationMeta(
    'hideBalances',
  );
  @override
  late final GeneratedColumn<bool> hideBalances = GeneratedColumn<bool>(
    'hide_balances',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_balances" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _onboardingCompletedMeta =
      const VerificationMeta('onboardingCompleted');
  @override
  late final GeneratedColumn<bool> onboardingCompleted = GeneratedColumn<bool>(
    'onboarding_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _themeColorValueMeta = const VerificationMeta(
    'themeColorValue',
  );
  @override
  late final GeneratedColumn<int> themeColorValue = GeneratedColumn<int>(
    'theme_color_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0xFF2D6A4F),
  );
  static const VerificationMeta _themeModeNameMeta = const VerificationMeta(
    'themeModeName',
  );
  @override
  late final GeneratedColumn<String> themeModeName = GeneratedColumn<String>(
    'theme_mode_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    currencyCode,
    defaultCycle,
    cycleBudgetCents,
    weekStartDay,
    paydayDayOfMonth,
    incomeScheduleType,
    incomeScheduleDays,
    hideBalances,
    onboardingCompleted,
    themeColorValue,
    themeModeName,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('default_cycle')) {
      context.handle(
        _defaultCycleMeta,
        defaultCycle.isAcceptableOrUnknown(
          data['default_cycle']!,
          _defaultCycleMeta,
        ),
      );
    }
    if (data.containsKey('cycle_budget_cents')) {
      context.handle(
        _cycleBudgetCentsMeta,
        cycleBudgetCents.isAcceptableOrUnknown(
          data['cycle_budget_cents']!,
          _cycleBudgetCentsMeta,
        ),
      );
    }
    if (data.containsKey('week_start_day')) {
      context.handle(
        _weekStartDayMeta,
        weekStartDay.isAcceptableOrUnknown(
          data['week_start_day']!,
          _weekStartDayMeta,
        ),
      );
    }
    if (data.containsKey('payday_day_of_month')) {
      context.handle(
        _paydayDayOfMonthMeta,
        paydayDayOfMonth.isAcceptableOrUnknown(
          data['payday_day_of_month']!,
          _paydayDayOfMonthMeta,
        ),
      );
    }
    if (data.containsKey('income_schedule_type')) {
      context.handle(
        _incomeScheduleTypeMeta,
        incomeScheduleType.isAcceptableOrUnknown(
          data['income_schedule_type']!,
          _incomeScheduleTypeMeta,
        ),
      );
    }
    if (data.containsKey('income_schedule_days')) {
      context.handle(
        _incomeScheduleDaysMeta,
        incomeScheduleDays.isAcceptableOrUnknown(
          data['income_schedule_days']!,
          _incomeScheduleDaysMeta,
        ),
      );
    }
    if (data.containsKey('hide_balances')) {
      context.handle(
        _hideBalancesMeta,
        hideBalances.isAcceptableOrUnknown(
          data['hide_balances']!,
          _hideBalancesMeta,
        ),
      );
    }
    if (data.containsKey('onboarding_completed')) {
      context.handle(
        _onboardingCompletedMeta,
        onboardingCompleted.isAcceptableOrUnknown(
          data['onboarding_completed']!,
          _onboardingCompletedMeta,
        ),
      );
    }
    if (data.containsKey('theme_color_value')) {
      context.handle(
        _themeColorValueMeta,
        themeColorValue.isAcceptableOrUnknown(
          data['theme_color_value']!,
          _themeColorValueMeta,
        ),
      );
    }
    if (data.containsKey('theme_mode_name')) {
      context.handle(
        _themeModeNameMeta,
        themeModeName.isAcceptableOrUnknown(
          data['theme_mode_name']!,
          _themeModeNameMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      defaultCycle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_cycle'],
      )!,
      cycleBudgetCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cycle_budget_cents'],
      )!,
      weekStartDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}week_start_day'],
      )!,
      paydayDayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payday_day_of_month'],
      )!,
      incomeScheduleType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_schedule_type'],
      )!,
      incomeScheduleDays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_schedule_days'],
      )!,
      hideBalances: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_balances'],
      )!,
      onboardingCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_completed'],
      )!,
      themeColorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}theme_color_value'],
      )!,
      themeModeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_mode_name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserProfilesTable createAlias(String alias) {
    return $UserProfilesTable(attachedDatabase, alias);
  }
}

class UserProfile extends DataClass implements Insertable<UserProfile> {
  final int id;
  final String name;
  final String currencyCode;
  final String defaultCycle;

  /// Optional overall cycle budget in integer minor units (e.g. centavos).
  final int cycleBudgetCents;

  /// 1 = Monday .. 7 = Sunday.
  final int weekStartDay;

  /// 1..31 preferred monthly cycle start / payday.
  final int paydayDayOfMonth;

  /// Income / payday cadence: 'daily' | 'weekly' | 'semi_monthly' | 'monthly'.
  final String incomeScheduleType;

  /// Comma-separated schedule days (e.g. '15,30', '30', '1', or weekday '5').
  final String incomeScheduleDays;
  final bool hideBalances;
  final bool onboardingCompleted;

  /// ARGB int for custom theme accent color (defaults to keepr sage green).
  final int themeColorValue;

  /// Persisted theme mode: 'system' | 'light' | 'dark'.
  final String themeModeName;
  final DateTime createdAt;
  final DateTime updatedAt;
  const UserProfile({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.defaultCycle,
    required this.cycleBudgetCents,
    required this.weekStartDay,
    required this.paydayDayOfMonth,
    required this.incomeScheduleType,
    required this.incomeScheduleDays,
    required this.hideBalances,
    required this.onboardingCompleted,
    required this.themeColorValue,
    required this.themeModeName,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['currency_code'] = Variable<String>(currencyCode);
    map['default_cycle'] = Variable<String>(defaultCycle);
    map['cycle_budget_cents'] = Variable<int>(cycleBudgetCents);
    map['week_start_day'] = Variable<int>(weekStartDay);
    map['payday_day_of_month'] = Variable<int>(paydayDayOfMonth);
    map['income_schedule_type'] = Variable<String>(incomeScheduleType);
    map['income_schedule_days'] = Variable<String>(incomeScheduleDays);
    map['hide_balances'] = Variable<bool>(hideBalances);
    map['onboarding_completed'] = Variable<bool>(onboardingCompleted);
    map['theme_color_value'] = Variable<int>(themeColorValue);
    map['theme_mode_name'] = Variable<String>(themeModeName);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserProfilesCompanion toCompanion(bool nullToAbsent) {
    return UserProfilesCompanion(
      id: Value(id),
      name: Value(name),
      currencyCode: Value(currencyCode),
      defaultCycle: Value(defaultCycle),
      cycleBudgetCents: Value(cycleBudgetCents),
      weekStartDay: Value(weekStartDay),
      paydayDayOfMonth: Value(paydayDayOfMonth),
      incomeScheduleType: Value(incomeScheduleType),
      incomeScheduleDays: Value(incomeScheduleDays),
      hideBalances: Value(hideBalances),
      onboardingCompleted: Value(onboardingCompleted),
      themeColorValue: Value(themeColorValue),
      themeModeName: Value(themeModeName),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserProfile(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      defaultCycle: serializer.fromJson<String>(json['defaultCycle']),
      cycleBudgetCents: serializer.fromJson<int>(json['cycleBudgetCents']),
      weekStartDay: serializer.fromJson<int>(json['weekStartDay']),
      paydayDayOfMonth: serializer.fromJson<int>(json['paydayDayOfMonth']),
      incomeScheduleType: serializer.fromJson<String>(
        json['incomeScheduleType'],
      ),
      incomeScheduleDays: serializer.fromJson<String>(
        json['incomeScheduleDays'],
      ),
      hideBalances: serializer.fromJson<bool>(json['hideBalances']),
      onboardingCompleted: serializer.fromJson<bool>(
        json['onboardingCompleted'],
      ),
      themeColorValue: serializer.fromJson<int>(json['themeColorValue']),
      themeModeName: serializer.fromJson<String>(json['themeModeName']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'defaultCycle': serializer.toJson<String>(defaultCycle),
      'cycleBudgetCents': serializer.toJson<int>(cycleBudgetCents),
      'weekStartDay': serializer.toJson<int>(weekStartDay),
      'paydayDayOfMonth': serializer.toJson<int>(paydayDayOfMonth),
      'incomeScheduleType': serializer.toJson<String>(incomeScheduleType),
      'incomeScheduleDays': serializer.toJson<String>(incomeScheduleDays),
      'hideBalances': serializer.toJson<bool>(hideBalances),
      'onboardingCompleted': serializer.toJson<bool>(onboardingCompleted),
      'themeColorValue': serializer.toJson<int>(themeColorValue),
      'themeModeName': serializer.toJson<String>(themeModeName),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserProfile copyWith({
    int? id,
    String? name,
    String? currencyCode,
    String? defaultCycle,
    int? cycleBudgetCents,
    int? weekStartDay,
    int? paydayDayOfMonth,
    String? incomeScheduleType,
    String? incomeScheduleDays,
    bool? hideBalances,
    bool? onboardingCompleted,
    int? themeColorValue,
    String? themeModeName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserProfile(
    id: id ?? this.id,
    name: name ?? this.name,
    currencyCode: currencyCode ?? this.currencyCode,
    defaultCycle: defaultCycle ?? this.defaultCycle,
    cycleBudgetCents: cycleBudgetCents ?? this.cycleBudgetCents,
    weekStartDay: weekStartDay ?? this.weekStartDay,
    paydayDayOfMonth: paydayDayOfMonth ?? this.paydayDayOfMonth,
    incomeScheduleType: incomeScheduleType ?? this.incomeScheduleType,
    incomeScheduleDays: incomeScheduleDays ?? this.incomeScheduleDays,
    hideBalances: hideBalances ?? this.hideBalances,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    themeColorValue: themeColorValue ?? this.themeColorValue,
    themeModeName: themeModeName ?? this.themeModeName,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserProfile copyWithCompanion(UserProfilesCompanion data) {
    return UserProfile(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      defaultCycle: data.defaultCycle.present
          ? data.defaultCycle.value
          : this.defaultCycle,
      cycleBudgetCents: data.cycleBudgetCents.present
          ? data.cycleBudgetCents.value
          : this.cycleBudgetCents,
      weekStartDay: data.weekStartDay.present
          ? data.weekStartDay.value
          : this.weekStartDay,
      paydayDayOfMonth: data.paydayDayOfMonth.present
          ? data.paydayDayOfMonth.value
          : this.paydayDayOfMonth,
      incomeScheduleType: data.incomeScheduleType.present
          ? data.incomeScheduleType.value
          : this.incomeScheduleType,
      incomeScheduleDays: data.incomeScheduleDays.present
          ? data.incomeScheduleDays.value
          : this.incomeScheduleDays,
      hideBalances: data.hideBalances.present
          ? data.hideBalances.value
          : this.hideBalances,
      onboardingCompleted: data.onboardingCompleted.present
          ? data.onboardingCompleted.value
          : this.onboardingCompleted,
      themeColorValue: data.themeColorValue.present
          ? data.themeColorValue.value
          : this.themeColorValue,
      themeModeName: data.themeModeName.present
          ? data.themeModeName.value
          : this.themeModeName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfile(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('defaultCycle: $defaultCycle, ')
          ..write('cycleBudgetCents: $cycleBudgetCents, ')
          ..write('weekStartDay: $weekStartDay, ')
          ..write('paydayDayOfMonth: $paydayDayOfMonth, ')
          ..write('incomeScheduleType: $incomeScheduleType, ')
          ..write('incomeScheduleDays: $incomeScheduleDays, ')
          ..write('hideBalances: $hideBalances, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('themeColorValue: $themeColorValue, ')
          ..write('themeModeName: $themeModeName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    currencyCode,
    defaultCycle,
    cycleBudgetCents,
    weekStartDay,
    paydayDayOfMonth,
    incomeScheduleType,
    incomeScheduleDays,
    hideBalances,
    onboardingCompleted,
    themeColorValue,
    themeModeName,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfile &&
          other.id == this.id &&
          other.name == this.name &&
          other.currencyCode == this.currencyCode &&
          other.defaultCycle == this.defaultCycle &&
          other.cycleBudgetCents == this.cycleBudgetCents &&
          other.weekStartDay == this.weekStartDay &&
          other.paydayDayOfMonth == this.paydayDayOfMonth &&
          other.incomeScheduleType == this.incomeScheduleType &&
          other.incomeScheduleDays == this.incomeScheduleDays &&
          other.hideBalances == this.hideBalances &&
          other.onboardingCompleted == this.onboardingCompleted &&
          other.themeColorValue == this.themeColorValue &&
          other.themeModeName == this.themeModeName &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class UserProfilesCompanion extends UpdateCompanion<UserProfile> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> currencyCode;
  final Value<String> defaultCycle;
  final Value<int> cycleBudgetCents;
  final Value<int> weekStartDay;
  final Value<int> paydayDayOfMonth;
  final Value<String> incomeScheduleType;
  final Value<String> incomeScheduleDays;
  final Value<bool> hideBalances;
  final Value<bool> onboardingCompleted;
  final Value<int> themeColorValue;
  final Value<String> themeModeName;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const UserProfilesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.defaultCycle = const Value.absent(),
    this.cycleBudgetCents = const Value.absent(),
    this.weekStartDay = const Value.absent(),
    this.paydayDayOfMonth = const Value.absent(),
    this.incomeScheduleType = const Value.absent(),
    this.incomeScheduleDays = const Value.absent(),
    this.hideBalances = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.themeColorValue = const Value.absent(),
    this.themeModeName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  UserProfilesCompanion.insert({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.defaultCycle = const Value.absent(),
    this.cycleBudgetCents = const Value.absent(),
    this.weekStartDay = const Value.absent(),
    this.paydayDayOfMonth = const Value.absent(),
    this.incomeScheduleType = const Value.absent(),
    this.incomeScheduleDays = const Value.absent(),
    this.hideBalances = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.themeColorValue = const Value.absent(),
    this.themeModeName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  static Insertable<UserProfile> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? currencyCode,
    Expression<String>? defaultCycle,
    Expression<int>? cycleBudgetCents,
    Expression<int>? weekStartDay,
    Expression<int>? paydayDayOfMonth,
    Expression<String>? incomeScheduleType,
    Expression<String>? incomeScheduleDays,
    Expression<bool>? hideBalances,
    Expression<bool>? onboardingCompleted,
    Expression<int>? themeColorValue,
    Expression<String>? themeModeName,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (defaultCycle != null) 'default_cycle': defaultCycle,
      if (cycleBudgetCents != null) 'cycle_budget_cents': cycleBudgetCents,
      if (weekStartDay != null) 'week_start_day': weekStartDay,
      if (paydayDayOfMonth != null) 'payday_day_of_month': paydayDayOfMonth,
      if (incomeScheduleType != null)
        'income_schedule_type': incomeScheduleType,
      if (incomeScheduleDays != null)
        'income_schedule_days': incomeScheduleDays,
      if (hideBalances != null) 'hide_balances': hideBalances,
      if (onboardingCompleted != null)
        'onboarding_completed': onboardingCompleted,
      if (themeColorValue != null) 'theme_color_value': themeColorValue,
      if (themeModeName != null) 'theme_mode_name': themeModeName,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  UserProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? currencyCode,
    Value<String>? defaultCycle,
    Value<int>? cycleBudgetCents,
    Value<int>? weekStartDay,
    Value<int>? paydayDayOfMonth,
    Value<String>? incomeScheduleType,
    Value<String>? incomeScheduleDays,
    Value<bool>? hideBalances,
    Value<bool>? onboardingCompleted,
    Value<int>? themeColorValue,
    Value<String>? themeModeName,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return UserProfilesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      currencyCode: currencyCode ?? this.currencyCode,
      defaultCycle: defaultCycle ?? this.defaultCycle,
      cycleBudgetCents: cycleBudgetCents ?? this.cycleBudgetCents,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      paydayDayOfMonth: paydayDayOfMonth ?? this.paydayDayOfMonth,
      incomeScheduleType: incomeScheduleType ?? this.incomeScheduleType,
      incomeScheduleDays: incomeScheduleDays ?? this.incomeScheduleDays,
      hideBalances: hideBalances ?? this.hideBalances,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeColorValue: themeColorValue ?? this.themeColorValue,
      themeModeName: themeModeName ?? this.themeModeName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (defaultCycle.present) {
      map['default_cycle'] = Variable<String>(defaultCycle.value);
    }
    if (cycleBudgetCents.present) {
      map['cycle_budget_cents'] = Variable<int>(cycleBudgetCents.value);
    }
    if (weekStartDay.present) {
      map['week_start_day'] = Variable<int>(weekStartDay.value);
    }
    if (paydayDayOfMonth.present) {
      map['payday_day_of_month'] = Variable<int>(paydayDayOfMonth.value);
    }
    if (incomeScheduleType.present) {
      map['income_schedule_type'] = Variable<String>(incomeScheduleType.value);
    }
    if (incomeScheduleDays.present) {
      map['income_schedule_days'] = Variable<String>(incomeScheduleDays.value);
    }
    if (hideBalances.present) {
      map['hide_balances'] = Variable<bool>(hideBalances.value);
    }
    if (onboardingCompleted.present) {
      map['onboarding_completed'] = Variable<bool>(onboardingCompleted.value);
    }
    if (themeColorValue.present) {
      map['theme_color_value'] = Variable<int>(themeColorValue.value);
    }
    if (themeModeName.present) {
      map['theme_mode_name'] = Variable<String>(themeModeName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfilesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('defaultCycle: $defaultCycle, ')
          ..write('cycleBudgetCents: $cycleBudgetCents, ')
          ..write('weekStartDay: $weekStartDay, ')
          ..write('paydayDayOfMonth: $paydayDayOfMonth, ')
          ..write('incomeScheduleType: $incomeScheduleType, ')
          ..write('incomeScheduleDays: $incomeScheduleDays, ')
          ..write('hideBalances: $hideBalances, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('themeColorValue: $themeColorValue, ')
          ..write('themeModeName: $themeModeName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 60,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('category'),
  );
  static const VerificationMeta _colorKeyMeta = const VerificationMeta(
    'colorKey',
  );
  @override
  late final GeneratedColumn<String> colorKey = GeneratedColumn<String>(
    'color_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('sage'),
  );
  static const VerificationMeta _budgetLimitCentsMeta = const VerificationMeta(
    'budgetLimitCents',
  );
  @override
  late final GeneratedColumn<int> budgetLimitCents = GeneratedColumn<int>(
    'budget_limit_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _budgetCycleMeta = const VerificationMeta(
    'budgetCycle',
  );
  @override
  late final GeneratedColumn<String> budgetCycle = GeneratedColumn<String>(
    'budget_cycle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('monthly'),
  );
  static const VerificationMeta _isRecurringMeta = const VerificationMeta(
    'isRecurring',
  );
  @override
  late final GeneratedColumn<bool> isRecurring = GeneratedColumn<bool>(
    'is_recurring',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_recurring" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dueDayOfMonthMeta = const VerificationMeta(
    'dueDayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dueDayOfMonth = GeneratedColumn<int>(
    'due_day_of_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _oneTimeDueDateMeta = const VerificationMeta(
    'oneTimeDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> oneTimeDueDate =
      GeneratedColumn<DateTime>(
        'one_time_due_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isWatchlistedMeta = const VerificationMeta(
    'isWatchlisted',
  );
  @override
  late final GeneratedColumn<bool> isWatchlisted = GeneratedColumn<bool>(
    'is_watchlisted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_watchlisted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rolloverEnabledMeta = const VerificationMeta(
    'rolloverEnabled',
  );
  @override
  late final GeneratedColumn<bool> rolloverEnabled = GeneratedColumn<bool>(
    'rollover_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("rollover_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    iconKey,
    colorKey,
    budgetLimitCents,
    budgetCycle,
    isRecurring,
    dueDayOfMonth,
    oneTimeDueDate,
    isWatchlisted,
    rolloverEnabled,
    isArchived,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    }
    if (data.containsKey('color_key')) {
      context.handle(
        _colorKeyMeta,
        colorKey.isAcceptableOrUnknown(data['color_key']!, _colorKeyMeta),
      );
    }
    if (data.containsKey('budget_limit_cents')) {
      context.handle(
        _budgetLimitCentsMeta,
        budgetLimitCents.isAcceptableOrUnknown(
          data['budget_limit_cents']!,
          _budgetLimitCentsMeta,
        ),
      );
    }
    if (data.containsKey('budget_cycle')) {
      context.handle(
        _budgetCycleMeta,
        budgetCycle.isAcceptableOrUnknown(
          data['budget_cycle']!,
          _budgetCycleMeta,
        ),
      );
    }
    if (data.containsKey('is_recurring')) {
      context.handle(
        _isRecurringMeta,
        isRecurring.isAcceptableOrUnknown(
          data['is_recurring']!,
          _isRecurringMeta,
        ),
      );
    }
    if (data.containsKey('due_day_of_month')) {
      context.handle(
        _dueDayOfMonthMeta,
        dueDayOfMonth.isAcceptableOrUnknown(
          data['due_day_of_month']!,
          _dueDayOfMonthMeta,
        ),
      );
    }
    if (data.containsKey('one_time_due_date')) {
      context.handle(
        _oneTimeDueDateMeta,
        oneTimeDueDate.isAcceptableOrUnknown(
          data['one_time_due_date']!,
          _oneTimeDueDateMeta,
        ),
      );
    }
    if (data.containsKey('is_watchlisted')) {
      context.handle(
        _isWatchlistedMeta,
        isWatchlisted.isAcceptableOrUnknown(
          data['is_watchlisted']!,
          _isWatchlistedMeta,
        ),
      );
    }
    if (data.containsKey('rollover_enabled')) {
      context.handle(
        _rolloverEnabledMeta,
        rolloverEnabled.isAcceptableOrUnknown(
          data['rollover_enabled']!,
          _rolloverEnabledMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      colorKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_key'],
      )!,
      budgetLimitCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}budget_limit_cents'],
      )!,
      budgetCycle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}budget_cycle'],
      )!,
      isRecurring: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_recurring'],
      )!,
      dueDayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day_of_month'],
      ),
      oneTimeDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}one_time_due_date'],
      ),
      isWatchlisted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_watchlisted'],
      )!,
      rolloverEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}rollover_enabled'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final int id;
  final String name;
  final String iconKey;
  final String colorKey;

  /// Budget limit in integer minor units (0 = no explicit limit).
  final int budgetLimitCents;
  final String budgetCycle;
  final bool isRecurring;
  final int? dueDayOfMonth;

  /// Specific due date when a bill's frequency is 'once'.
  final DateTime? oneTimeDueDate;
  final bool isWatchlisted;
  final bool rolloverEnabled;
  final bool isArchived;
  final int sortOrder;
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorKey,
    required this.budgetLimitCents,
    required this.budgetCycle,
    required this.isRecurring,
    this.dueDayOfMonth,
    this.oneTimeDueDate,
    required this.isWatchlisted,
    required this.rolloverEnabled,
    required this.isArchived,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon_key'] = Variable<String>(iconKey);
    map['color_key'] = Variable<String>(colorKey);
    map['budget_limit_cents'] = Variable<int>(budgetLimitCents);
    map['budget_cycle'] = Variable<String>(budgetCycle);
    map['is_recurring'] = Variable<bool>(isRecurring);
    if (!nullToAbsent || dueDayOfMonth != null) {
      map['due_day_of_month'] = Variable<int>(dueDayOfMonth);
    }
    if (!nullToAbsent || oneTimeDueDate != null) {
      map['one_time_due_date'] = Variable<DateTime>(oneTimeDueDate);
    }
    map['is_watchlisted'] = Variable<bool>(isWatchlisted);
    map['rollover_enabled'] = Variable<bool>(rolloverEnabled);
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      iconKey: Value(iconKey),
      colorKey: Value(colorKey),
      budgetLimitCents: Value(budgetLimitCents),
      budgetCycle: Value(budgetCycle),
      isRecurring: Value(isRecurring),
      dueDayOfMonth: dueDayOfMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDayOfMonth),
      oneTimeDueDate: oneTimeDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(oneTimeDueDate),
      isWatchlisted: Value(isWatchlisted),
      rolloverEnabled: Value(rolloverEnabled),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      colorKey: serializer.fromJson<String>(json['colorKey']),
      budgetLimitCents: serializer.fromJson<int>(json['budgetLimitCents']),
      budgetCycle: serializer.fromJson<String>(json['budgetCycle']),
      isRecurring: serializer.fromJson<bool>(json['isRecurring']),
      dueDayOfMonth: serializer.fromJson<int?>(json['dueDayOfMonth']),
      oneTimeDueDate: serializer.fromJson<DateTime?>(json['oneTimeDueDate']),
      isWatchlisted: serializer.fromJson<bool>(json['isWatchlisted']),
      rolloverEnabled: serializer.fromJson<bool>(json['rolloverEnabled']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'iconKey': serializer.toJson<String>(iconKey),
      'colorKey': serializer.toJson<String>(colorKey),
      'budgetLimitCents': serializer.toJson<int>(budgetLimitCents),
      'budgetCycle': serializer.toJson<String>(budgetCycle),
      'isRecurring': serializer.toJson<bool>(isRecurring),
      'dueDayOfMonth': serializer.toJson<int?>(dueDayOfMonth),
      'oneTimeDueDate': serializer.toJson<DateTime?>(oneTimeDueDate),
      'isWatchlisted': serializer.toJson<bool>(isWatchlisted),
      'rolloverEnabled': serializer.toJson<bool>(rolloverEnabled),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Category copyWith({
    int? id,
    String? name,
    String? iconKey,
    String? colorKey,
    int? budgetLimitCents,
    String? budgetCycle,
    bool? isRecurring,
    Value<int?> dueDayOfMonth = const Value.absent(),
    Value<DateTime?> oneTimeDueDate = const Value.absent(),
    bool? isWatchlisted,
    bool? rolloverEnabled,
    bool? isArchived,
    int? sortOrder,
  }) => Category(
    id: id ?? this.id,
    name: name ?? this.name,
    iconKey: iconKey ?? this.iconKey,
    colorKey: colorKey ?? this.colorKey,
    budgetLimitCents: budgetLimitCents ?? this.budgetLimitCents,
    budgetCycle: budgetCycle ?? this.budgetCycle,
    isRecurring: isRecurring ?? this.isRecurring,
    dueDayOfMonth: dueDayOfMonth.present
        ? dueDayOfMonth.value
        : this.dueDayOfMonth,
    oneTimeDueDate: oneTimeDueDate.present
        ? oneTimeDueDate.value
        : this.oneTimeDueDate,
    isWatchlisted: isWatchlisted ?? this.isWatchlisted,
    rolloverEnabled: rolloverEnabled ?? this.rolloverEnabled,
    isArchived: isArchived ?? this.isArchived,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      colorKey: data.colorKey.present ? data.colorKey.value : this.colorKey,
      budgetLimitCents: data.budgetLimitCents.present
          ? data.budgetLimitCents.value
          : this.budgetLimitCents,
      budgetCycle: data.budgetCycle.present
          ? data.budgetCycle.value
          : this.budgetCycle,
      isRecurring: data.isRecurring.present
          ? data.isRecurring.value
          : this.isRecurring,
      dueDayOfMonth: data.dueDayOfMonth.present
          ? data.dueDayOfMonth.value
          : this.dueDayOfMonth,
      oneTimeDueDate: data.oneTimeDueDate.present
          ? data.oneTimeDueDate.value
          : this.oneTimeDueDate,
      isWatchlisted: data.isWatchlisted.present
          ? data.isWatchlisted.value
          : this.isWatchlisted,
      rolloverEnabled: data.rolloverEnabled.present
          ? data.rolloverEnabled.value
          : this.rolloverEnabled,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorKey: $colorKey, ')
          ..write('budgetLimitCents: $budgetLimitCents, ')
          ..write('budgetCycle: $budgetCycle, ')
          ..write('isRecurring: $isRecurring, ')
          ..write('dueDayOfMonth: $dueDayOfMonth, ')
          ..write('oneTimeDueDate: $oneTimeDueDate, ')
          ..write('isWatchlisted: $isWatchlisted, ')
          ..write('rolloverEnabled: $rolloverEnabled, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    iconKey,
    colorKey,
    budgetLimitCents,
    budgetCycle,
    isRecurring,
    dueDayOfMonth,
    oneTimeDueDate,
    isWatchlisted,
    rolloverEnabled,
    isArchived,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconKey == this.iconKey &&
          other.colorKey == this.colorKey &&
          other.budgetLimitCents == this.budgetLimitCents &&
          other.budgetCycle == this.budgetCycle &&
          other.isRecurring == this.isRecurring &&
          other.dueDayOfMonth == this.dueDayOfMonth &&
          other.oneTimeDueDate == this.oneTimeDueDate &&
          other.isWatchlisted == this.isWatchlisted &&
          other.rolloverEnabled == this.rolloverEnabled &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> iconKey;
  final Value<String> colorKey;
  final Value<int> budgetLimitCents;
  final Value<String> budgetCycle;
  final Value<bool> isRecurring;
  final Value<int?> dueDayOfMonth;
  final Value<DateTime?> oneTimeDueDate;
  final Value<bool> isWatchlisted;
  final Value<bool> rolloverEnabled;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.colorKey = const Value.absent(),
    this.budgetLimitCents = const Value.absent(),
    this.budgetCycle = const Value.absent(),
    this.isRecurring = const Value.absent(),
    this.dueDayOfMonth = const Value.absent(),
    this.oneTimeDueDate = const Value.absent(),
    this.isWatchlisted = const Value.absent(),
    this.rolloverEnabled = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.iconKey = const Value.absent(),
    this.colorKey = const Value.absent(),
    this.budgetLimitCents = const Value.absent(),
    this.budgetCycle = const Value.absent(),
    this.isRecurring = const Value.absent(),
    this.dueDayOfMonth = const Value.absent(),
    this.oneTimeDueDate = const Value.absent(),
    this.isWatchlisted = const Value.absent(),
    this.rolloverEnabled = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Category> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? iconKey,
    Expression<String>? colorKey,
    Expression<int>? budgetLimitCents,
    Expression<String>? budgetCycle,
    Expression<bool>? isRecurring,
    Expression<int>? dueDayOfMonth,
    Expression<DateTime>? oneTimeDueDate,
    Expression<bool>? isWatchlisted,
    Expression<bool>? rolloverEnabled,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconKey != null) 'icon_key': iconKey,
      if (colorKey != null) 'color_key': colorKey,
      if (budgetLimitCents != null) 'budget_limit_cents': budgetLimitCents,
      if (budgetCycle != null) 'budget_cycle': budgetCycle,
      if (isRecurring != null) 'is_recurring': isRecurring,
      if (dueDayOfMonth != null) 'due_day_of_month': dueDayOfMonth,
      if (oneTimeDueDate != null) 'one_time_due_date': oneTimeDueDate,
      if (isWatchlisted != null) 'is_watchlisted': isWatchlisted,
      if (rolloverEnabled != null) 'rollover_enabled': rolloverEnabled,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? iconKey,
    Value<String>? colorKey,
    Value<int>? budgetLimitCents,
    Value<String>? budgetCycle,
    Value<bool>? isRecurring,
    Value<int?>? dueDayOfMonth,
    Value<DateTime?>? oneTimeDueDate,
    Value<bool>? isWatchlisted,
    Value<bool>? rolloverEnabled,
    Value<bool>? isArchived,
    Value<int>? sortOrder,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      budgetLimitCents: budgetLimitCents ?? this.budgetLimitCents,
      budgetCycle: budgetCycle ?? this.budgetCycle,
      isRecurring: isRecurring ?? this.isRecurring,
      dueDayOfMonth: dueDayOfMonth ?? this.dueDayOfMonth,
      oneTimeDueDate: oneTimeDueDate ?? this.oneTimeDueDate,
      isWatchlisted: isWatchlisted ?? this.isWatchlisted,
      rolloverEnabled: rolloverEnabled ?? this.rolloverEnabled,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (colorKey.present) {
      map['color_key'] = Variable<String>(colorKey.value);
    }
    if (budgetLimitCents.present) {
      map['budget_limit_cents'] = Variable<int>(budgetLimitCents.value);
    }
    if (budgetCycle.present) {
      map['budget_cycle'] = Variable<String>(budgetCycle.value);
    }
    if (isRecurring.present) {
      map['is_recurring'] = Variable<bool>(isRecurring.value);
    }
    if (dueDayOfMonth.present) {
      map['due_day_of_month'] = Variable<int>(dueDayOfMonth.value);
    }
    if (oneTimeDueDate.present) {
      map['one_time_due_date'] = Variable<DateTime>(oneTimeDueDate.value);
    }
    if (isWatchlisted.present) {
      map['is_watchlisted'] = Variable<bool>(isWatchlisted.value);
    }
    if (rolloverEnabled.present) {
      map['rollover_enabled'] = Variable<bool>(rolloverEnabled.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorKey: $colorKey, ')
          ..write('budgetLimitCents: $budgetLimitCents, ')
          ..write('budgetCycle: $budgetCycle, ')
          ..write('isRecurring: $isRecurring, ')
          ..write('dueDayOfMonth: $dueDayOfMonth, ')
          ..write('oneTimeDueDate: $oneTimeDueDate, ')
          ..write('isWatchlisted: $isWatchlisted, ')
          ..write('rolloverEnabled: $rolloverEnabled, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, Transaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryTypeMeta = const VerificationMeta(
    'entryType',
  );
  @override
  late final GeneratedColumn<String> entryType = GeneratedColumn<String>(
    'entry_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('expense'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    categoryId,
    amountCents,
    entryType,
    note,
    occurredAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Transaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('entry_type')) {
      context.handle(
        _entryTypeMeta,
        entryType.isAcceptableOrUnknown(data['entry_type']!, _entryTypeMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transaction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      entryType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_type'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class Transaction extends DataClass implements Insertable<Transaction> {
  final int id;
  final int categoryId;

  /// Always positive integer minor units (never floating-point double).
  final int amountCents;

  /// 'expense' or 'income'.
  final String entryType;
  final String note;
  final DateTime occurredAt;
  final DateTime createdAt;
  const Transaction({
    required this.id,
    required this.categoryId,
    required this.amountCents,
    required this.entryType,
    required this.note,
    required this.occurredAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['category_id'] = Variable<int>(categoryId);
    map['amount_cents'] = Variable<int>(amountCents);
    map['entry_type'] = Variable<String>(entryType);
    map['note'] = Variable<String>(note);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      categoryId: Value(categoryId),
      amountCents: Value(amountCents),
      entryType: Value(entryType),
      note: Value(note),
      occurredAt: Value(occurredAt),
      createdAt: Value(createdAt),
    );
  }

  factory Transaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transaction(
      id: serializer.fromJson<int>(json['id']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      entryType: serializer.fromJson<String>(json['entryType']),
      note: serializer.fromJson<String>(json['note']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'categoryId': serializer.toJson<int>(categoryId),
      'amountCents': serializer.toJson<int>(amountCents),
      'entryType': serializer.toJson<String>(entryType),
      'note': serializer.toJson<String>(note),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Transaction copyWith({
    int? id,
    int? categoryId,
    int? amountCents,
    String? entryType,
    String? note,
    DateTime? occurredAt,
    DateTime? createdAt,
  }) => Transaction(
    id: id ?? this.id,
    categoryId: categoryId ?? this.categoryId,
    amountCents: amountCents ?? this.amountCents,
    entryType: entryType ?? this.entryType,
    note: note ?? this.note,
    occurredAt: occurredAt ?? this.occurredAt,
    createdAt: createdAt ?? this.createdAt,
  );
  Transaction copyWithCompanion(TransactionsCompanion data) {
    return Transaction(
      id: data.id.present ? data.id.value : this.id,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      entryType: data.entryType.present ? data.entryType.value : this.entryType,
      note: data.note.present ? data.note.value : this.note,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transaction(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountCents: $amountCents, ')
          ..write('entryType: $entryType, ')
          ..write('note: $note, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    categoryId,
    amountCents,
    entryType,
    note,
    occurredAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transaction &&
          other.id == this.id &&
          other.categoryId == this.categoryId &&
          other.amountCents == this.amountCents &&
          other.entryType == this.entryType &&
          other.note == this.note &&
          other.occurredAt == this.occurredAt &&
          other.createdAt == this.createdAt);
}

class TransactionsCompanion extends UpdateCompanion<Transaction> {
  final Value<int> id;
  final Value<int> categoryId;
  final Value<int> amountCents;
  final Value<String> entryType;
  final Value<String> note;
  final Value<DateTime> occurredAt;
  final Value<DateTime> createdAt;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.entryType = const Value.absent(),
    this.note = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  TransactionsCompanion.insert({
    this.id = const Value.absent(),
    required int categoryId,
    required int amountCents,
    this.entryType = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime occurredAt,
    this.createdAt = const Value.absent(),
  }) : categoryId = Value(categoryId),
       amountCents = Value(amountCents),
       occurredAt = Value(occurredAt);
  static Insertable<Transaction> custom({
    Expression<int>? id,
    Expression<int>? categoryId,
    Expression<int>? amountCents,
    Expression<String>? entryType,
    Expression<String>? note,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categoryId != null) 'category_id': categoryId,
      if (amountCents != null) 'amount_cents': amountCents,
      if (entryType != null) 'entry_type': entryType,
      if (note != null) 'note': note,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  TransactionsCompanion copyWith({
    Value<int>? id,
    Value<int>? categoryId,
    Value<int>? amountCents,
    Value<String>? entryType,
    Value<String>? note,
    Value<DateTime>? occurredAt,
    Value<DateTime>? createdAt,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amountCents: amountCents ?? this.amountCents,
      entryType: entryType ?? this.entryType,
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (entryType.present) {
      map['entry_type'] = Variable<String>(entryType.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountCents: $amountCents, ')
          ..write('entryType: $entryType, ')
          ..write('note: $note, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $KeepJarsTable extends KeepJars with TableInfo<$KeepJarsTable, KeepJar> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeepJarsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 60,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('savings'),
  );
  static const VerificationMeta _colorKeyMeta = const VerificationMeta(
    'colorKey',
  );
  @override
  late final GeneratedColumn<String> colorKey = GeneratedColumn<String>(
    'color_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('sage'),
  );
  static const VerificationMeta _targetCentsMeta = const VerificationMeta(
    'targetCents',
  );
  @override
  late final GeneratedColumn<int> targetCents = GeneratedColumn<int>(
    'target_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _savedCentsMeta = const VerificationMeta(
    'savedCents',
  );
  @override
  late final GeneratedColumn<int> savedCents = GeneratedColumn<int>(
    'saved_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _budgetLimitCentsMeta = const VerificationMeta(
    'budgetLimitCents',
  );
  @override
  late final GeneratedColumn<int> budgetLimitCents = GeneratedColumn<int>(
    'budget_limit_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _budgetCycleMeta = const VerificationMeta(
    'budgetCycle',
  );
  @override
  late final GeneratedColumn<String> budgetCycle = GeneratedColumn<String>(
    'budget_cycle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('monthly'),
  );
  static const VerificationMeta _targetDateMeta = const VerificationMeta(
    'targetDate',
  );
  @override
  late final GeneratedColumn<DateTime> targetDate = GeneratedColumn<DateTime>(
    'target_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    iconKey,
    colorKey,
    targetCents,
    savedCents,
    budgetLimitCents,
    budgetCycle,
    targetDate,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'keep_jars';
  @override
  VerificationContext validateIntegrity(
    Insertable<KeepJar> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    }
    if (data.containsKey('color_key')) {
      context.handle(
        _colorKeyMeta,
        colorKey.isAcceptableOrUnknown(data['color_key']!, _colorKeyMeta),
      );
    }
    if (data.containsKey('target_cents')) {
      context.handle(
        _targetCentsMeta,
        targetCents.isAcceptableOrUnknown(
          data['target_cents']!,
          _targetCentsMeta,
        ),
      );
    }
    if (data.containsKey('saved_cents')) {
      context.handle(
        _savedCentsMeta,
        savedCents.isAcceptableOrUnknown(data['saved_cents']!, _savedCentsMeta),
      );
    }
    if (data.containsKey('budget_limit_cents')) {
      context.handle(
        _budgetLimitCentsMeta,
        budgetLimitCents.isAcceptableOrUnknown(
          data['budget_limit_cents']!,
          _budgetLimitCentsMeta,
        ),
      );
    }
    if (data.containsKey('budget_cycle')) {
      context.handle(
        _budgetCycleMeta,
        budgetCycle.isAcceptableOrUnknown(
          data['budget_cycle']!,
          _budgetCycleMeta,
        ),
      );
    }
    if (data.containsKey('target_date')) {
      context.handle(
        _targetDateMeta,
        targetDate.isAcceptableOrUnknown(data['target_date']!, _targetDateMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KeepJar map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeepJar(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      colorKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_key'],
      )!,
      targetCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_cents'],
      )!,
      savedCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}saved_cents'],
      )!,
      budgetLimitCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}budget_limit_cents'],
      )!,
      budgetCycle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}budget_cycle'],
      )!,
      targetDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}target_date'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $KeepJarsTable createAlias(String alias) {
    return $KeepJarsTable(attachedDatabase, alias);
  }
}

class KeepJar extends DataClass implements Insertable<KeepJar> {
  final int id;
  final String name;
  final String iconKey;
  final String colorKey;

  /// Optional goal target in integer minor units (0 = open-ended jar).
  final int targetCents;
  final int savedCents;

  /// Optional cycle budget allocated to this jar (auto-reserved from budget).
  final int budgetLimitCents;
  final String budgetCycle;
  final DateTime? targetDate;
  final DateTime createdAt;
  const KeepJar({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorKey,
    required this.targetCents,
    required this.savedCents,
    required this.budgetLimitCents,
    required this.budgetCycle,
    this.targetDate,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon_key'] = Variable<String>(iconKey);
    map['color_key'] = Variable<String>(colorKey);
    map['target_cents'] = Variable<int>(targetCents);
    map['saved_cents'] = Variable<int>(savedCents);
    map['budget_limit_cents'] = Variable<int>(budgetLimitCents);
    map['budget_cycle'] = Variable<String>(budgetCycle);
    if (!nullToAbsent || targetDate != null) {
      map['target_date'] = Variable<DateTime>(targetDate);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  KeepJarsCompanion toCompanion(bool nullToAbsent) {
    return KeepJarsCompanion(
      id: Value(id),
      name: Value(name),
      iconKey: Value(iconKey),
      colorKey: Value(colorKey),
      targetCents: Value(targetCents),
      savedCents: Value(savedCents),
      budgetLimitCents: Value(budgetLimitCents),
      budgetCycle: Value(budgetCycle),
      targetDate: targetDate == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDate),
      createdAt: Value(createdAt),
    );
  }

  factory KeepJar.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeepJar(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      colorKey: serializer.fromJson<String>(json['colorKey']),
      targetCents: serializer.fromJson<int>(json['targetCents']),
      savedCents: serializer.fromJson<int>(json['savedCents']),
      budgetLimitCents: serializer.fromJson<int>(json['budgetLimitCents']),
      budgetCycle: serializer.fromJson<String>(json['budgetCycle']),
      targetDate: serializer.fromJson<DateTime?>(json['targetDate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'iconKey': serializer.toJson<String>(iconKey),
      'colorKey': serializer.toJson<String>(colorKey),
      'targetCents': serializer.toJson<int>(targetCents),
      'savedCents': serializer.toJson<int>(savedCents),
      'budgetLimitCents': serializer.toJson<int>(budgetLimitCents),
      'budgetCycle': serializer.toJson<String>(budgetCycle),
      'targetDate': serializer.toJson<DateTime?>(targetDate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  KeepJar copyWith({
    int? id,
    String? name,
    String? iconKey,
    String? colorKey,
    int? targetCents,
    int? savedCents,
    int? budgetLimitCents,
    String? budgetCycle,
    Value<DateTime?> targetDate = const Value.absent(),
    DateTime? createdAt,
  }) => KeepJar(
    id: id ?? this.id,
    name: name ?? this.name,
    iconKey: iconKey ?? this.iconKey,
    colorKey: colorKey ?? this.colorKey,
    targetCents: targetCents ?? this.targetCents,
    savedCents: savedCents ?? this.savedCents,
    budgetLimitCents: budgetLimitCents ?? this.budgetLimitCents,
    budgetCycle: budgetCycle ?? this.budgetCycle,
    targetDate: targetDate.present ? targetDate.value : this.targetDate,
    createdAt: createdAt ?? this.createdAt,
  );
  KeepJar copyWithCompanion(KeepJarsCompanion data) {
    return KeepJar(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      colorKey: data.colorKey.present ? data.colorKey.value : this.colorKey,
      targetCents: data.targetCents.present
          ? data.targetCents.value
          : this.targetCents,
      savedCents: data.savedCents.present
          ? data.savedCents.value
          : this.savedCents,
      budgetLimitCents: data.budgetLimitCents.present
          ? data.budgetLimitCents.value
          : this.budgetLimitCents,
      budgetCycle: data.budgetCycle.present
          ? data.budgetCycle.value
          : this.budgetCycle,
      targetDate: data.targetDate.present
          ? data.targetDate.value
          : this.targetDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeepJar(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorKey: $colorKey, ')
          ..write('targetCents: $targetCents, ')
          ..write('savedCents: $savedCents, ')
          ..write('budgetLimitCents: $budgetLimitCents, ')
          ..write('budgetCycle: $budgetCycle, ')
          ..write('targetDate: $targetDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    iconKey,
    colorKey,
    targetCents,
    savedCents,
    budgetLimitCents,
    budgetCycle,
    targetDate,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeepJar &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconKey == this.iconKey &&
          other.colorKey == this.colorKey &&
          other.targetCents == this.targetCents &&
          other.savedCents == this.savedCents &&
          other.budgetLimitCents == this.budgetLimitCents &&
          other.budgetCycle == this.budgetCycle &&
          other.targetDate == this.targetDate &&
          other.createdAt == this.createdAt);
}

class KeepJarsCompanion extends UpdateCompanion<KeepJar> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> iconKey;
  final Value<String> colorKey;
  final Value<int> targetCents;
  final Value<int> savedCents;
  final Value<int> budgetLimitCents;
  final Value<String> budgetCycle;
  final Value<DateTime?> targetDate;
  final Value<DateTime> createdAt;
  const KeepJarsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.colorKey = const Value.absent(),
    this.targetCents = const Value.absent(),
    this.savedCents = const Value.absent(),
    this.budgetLimitCents = const Value.absent(),
    this.budgetCycle = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  KeepJarsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.iconKey = const Value.absent(),
    this.colorKey = const Value.absent(),
    this.targetCents = const Value.absent(),
    this.savedCents = const Value.absent(),
    this.budgetLimitCents = const Value.absent(),
    this.budgetCycle = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<KeepJar> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? iconKey,
    Expression<String>? colorKey,
    Expression<int>? targetCents,
    Expression<int>? savedCents,
    Expression<int>? budgetLimitCents,
    Expression<String>? budgetCycle,
    Expression<DateTime>? targetDate,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconKey != null) 'icon_key': iconKey,
      if (colorKey != null) 'color_key': colorKey,
      if (targetCents != null) 'target_cents': targetCents,
      if (savedCents != null) 'saved_cents': savedCents,
      if (budgetLimitCents != null) 'budget_limit_cents': budgetLimitCents,
      if (budgetCycle != null) 'budget_cycle': budgetCycle,
      if (targetDate != null) 'target_date': targetDate,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  KeepJarsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? iconKey,
    Value<String>? colorKey,
    Value<int>? targetCents,
    Value<int>? savedCents,
    Value<int>? budgetLimitCents,
    Value<String>? budgetCycle,
    Value<DateTime?>? targetDate,
    Value<DateTime>? createdAt,
  }) {
    return KeepJarsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      targetCents: targetCents ?? this.targetCents,
      savedCents: savedCents ?? this.savedCents,
      budgetLimitCents: budgetLimitCents ?? this.budgetLimitCents,
      budgetCycle: budgetCycle ?? this.budgetCycle,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (colorKey.present) {
      map['color_key'] = Variable<String>(colorKey.value);
    }
    if (targetCents.present) {
      map['target_cents'] = Variable<int>(targetCents.value);
    }
    if (savedCents.present) {
      map['saved_cents'] = Variable<int>(savedCents.value);
    }
    if (budgetLimitCents.present) {
      map['budget_limit_cents'] = Variable<int>(budgetLimitCents.value);
    }
    if (budgetCycle.present) {
      map['budget_cycle'] = Variable<String>(budgetCycle.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<DateTime>(targetDate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeepJarsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorKey: $colorKey, ')
          ..write('targetCents: $targetCents, ')
          ..write('savedCents: $savedCents, ')
          ..write('budgetLimitCents: $budgetLimitCents, ')
          ..write('budgetCycle: $budgetCycle, ')
          ..write('targetDate: $targetDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $JarEntriesTable extends JarEntries
    with TableInfo<$JarEntriesTable, JarEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JarEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _jarIdMeta = const VerificationMeta('jarId');
  @override
  late final GeneratedColumn<int> jarId = GeneratedColumn<int>(
    'jar_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES keep_jars (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _deltaCentsMeta = const VerificationMeta(
    'deltaCents',
  );
  @override
  late final GeneratedColumn<int> deltaCents = GeneratedColumn<int>(
    'delta_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    jarId,
    deltaCents,
    reason,
    occurredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jar_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<JarEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jar_id')) {
      context.handle(
        _jarIdMeta,
        jarId.isAcceptableOrUnknown(data['jar_id']!, _jarIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jarIdMeta);
    }
    if (data.containsKey('delta_cents')) {
      context.handle(
        _deltaCentsMeta,
        deltaCents.isAcceptableOrUnknown(data['delta_cents']!, _deltaCentsMeta),
      );
    } else if (isInserting) {
      context.missing(_deltaCentsMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JarEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JarEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      jarId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}jar_id'],
      )!,
      deltaCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delta_cents'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
    );
  }

  @override
  $JarEntriesTable createAlias(String alias) {
    return $JarEntriesTable(attachedDatabase, alias);
  }
}

class JarEntry extends DataClass implements Insertable<JarEntry> {
  final int id;
  final int jarId;

  /// Positive for money added, negative for money reduced/withdrawn.
  final int deltaCents;
  final String reason;
  final DateTime occurredAt;
  const JarEntry({
    required this.id,
    required this.jarId,
    required this.deltaCents,
    required this.reason,
    required this.occurredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jar_id'] = Variable<int>(jarId);
    map['delta_cents'] = Variable<int>(deltaCents);
    map['reason'] = Variable<String>(reason);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    return map;
  }

  JarEntriesCompanion toCompanion(bool nullToAbsent) {
    return JarEntriesCompanion(
      id: Value(id),
      jarId: Value(jarId),
      deltaCents: Value(deltaCents),
      reason: Value(reason),
      occurredAt: Value(occurredAt),
    );
  }

  factory JarEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JarEntry(
      id: serializer.fromJson<int>(json['id']),
      jarId: serializer.fromJson<int>(json['jarId']),
      deltaCents: serializer.fromJson<int>(json['deltaCents']),
      reason: serializer.fromJson<String>(json['reason']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jarId': serializer.toJson<int>(jarId),
      'deltaCents': serializer.toJson<int>(deltaCents),
      'reason': serializer.toJson<String>(reason),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
    };
  }

  JarEntry copyWith({
    int? id,
    int? jarId,
    int? deltaCents,
    String? reason,
    DateTime? occurredAt,
  }) => JarEntry(
    id: id ?? this.id,
    jarId: jarId ?? this.jarId,
    deltaCents: deltaCents ?? this.deltaCents,
    reason: reason ?? this.reason,
    occurredAt: occurredAt ?? this.occurredAt,
  );
  JarEntry copyWithCompanion(JarEntriesCompanion data) {
    return JarEntry(
      id: data.id.present ? data.id.value : this.id,
      jarId: data.jarId.present ? data.jarId.value : this.jarId,
      deltaCents: data.deltaCents.present
          ? data.deltaCents.value
          : this.deltaCents,
      reason: data.reason.present ? data.reason.value : this.reason,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JarEntry(')
          ..write('id: $id, ')
          ..write('jarId: $jarId, ')
          ..write('deltaCents: $deltaCents, ')
          ..write('reason: $reason, ')
          ..write('occurredAt: $occurredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, jarId, deltaCents, reason, occurredAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JarEntry &&
          other.id == this.id &&
          other.jarId == this.jarId &&
          other.deltaCents == this.deltaCents &&
          other.reason == this.reason &&
          other.occurredAt == this.occurredAt);
}

class JarEntriesCompanion extends UpdateCompanion<JarEntry> {
  final Value<int> id;
  final Value<int> jarId;
  final Value<int> deltaCents;
  final Value<String> reason;
  final Value<DateTime> occurredAt;
  const JarEntriesCompanion({
    this.id = const Value.absent(),
    this.jarId = const Value.absent(),
    this.deltaCents = const Value.absent(),
    this.reason = const Value.absent(),
    this.occurredAt = const Value.absent(),
  });
  JarEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int jarId,
    required int deltaCents,
    this.reason = const Value.absent(),
    this.occurredAt = const Value.absent(),
  }) : jarId = Value(jarId),
       deltaCents = Value(deltaCents);
  static Insertable<JarEntry> custom({
    Expression<int>? id,
    Expression<int>? jarId,
    Expression<int>? deltaCents,
    Expression<String>? reason,
    Expression<DateTime>? occurredAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jarId != null) 'jar_id': jarId,
      if (deltaCents != null) 'delta_cents': deltaCents,
      if (reason != null) 'reason': reason,
      if (occurredAt != null) 'occurred_at': occurredAt,
    });
  }

  JarEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? jarId,
    Value<int>? deltaCents,
    Value<String>? reason,
    Value<DateTime>? occurredAt,
  }) {
    return JarEntriesCompanion(
      id: id ?? this.id,
      jarId: jarId ?? this.jarId,
      deltaCents: deltaCents ?? this.deltaCents,
      reason: reason ?? this.reason,
      occurredAt: occurredAt ?? this.occurredAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jarId.present) {
      map['jar_id'] = Variable<int>(jarId.value);
    }
    if (deltaCents.present) {
      map['delta_cents'] = Variable<int>(deltaCents.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JarEntriesCompanion(')
          ..write('id: $id, ')
          ..write('jarId: $jarId, ')
          ..write('deltaCents: $deltaCents, ')
          ..write('reason: $reason, ')
          ..write('occurredAt: $occurredAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UserProfilesTable userProfiles = $UserProfilesTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $KeepJarsTable keepJars = $KeepJarsTable(this);
  late final $JarEntriesTable jarEntries = $JarEntriesTable(this);
  late final Index idxTransactionsOccurredAt = Index(
    'idx_transactions_occurred_at',
    'CREATE INDEX idx_transactions_occurred_at ON transactions (occurred_at)',
  );
  late final Index idxTransactionsCategoryId = Index(
    'idx_transactions_category_id',
    'CREATE INDEX idx_transactions_category_id ON transactions (category_id)',
  );
  late final Index idxJarEntriesJarId = Index(
    'idx_jar_entries_jar_id',
    'CREATE INDEX idx_jar_entries_jar_id ON jar_entries (jar_id)',
  );
  late final Index idxJarEntriesOccurredAt = Index(
    'idx_jar_entries_occurred_at',
    'CREATE INDEX idx_jar_entries_occurred_at ON jar_entries (occurred_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    userProfiles,
    categories,
    transactions,
    keepJars,
    jarEntries,
    idxTransactionsOccurredAt,
    idxTransactionsCategoryId,
    idxJarEntriesJarId,
    idxJarEntriesOccurredAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'keep_jars',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('jar_entries', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$UserProfilesTableCreateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> currencyCode,
      Value<String> defaultCycle,
      Value<int> cycleBudgetCents,
      Value<int> weekStartDay,
      Value<int> paydayDayOfMonth,
      Value<String> incomeScheduleType,
      Value<String> incomeScheduleDays,
      Value<bool> hideBalances,
      Value<bool> onboardingCompleted,
      Value<int> themeColorValue,
      Value<String> themeModeName,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$UserProfilesTableUpdateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> currencyCode,
      Value<String> defaultCycle,
      Value<int> cycleBudgetCents,
      Value<int> weekStartDay,
      Value<int> paydayDayOfMonth,
      Value<String> incomeScheduleType,
      Value<String> incomeScheduleDays,
      Value<bool> hideBalances,
      Value<bool> onboardingCompleted,
      Value<int> themeColorValue,
      Value<String> themeModeName,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$UserProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultCycle => $composableBuilder(
    column: $table.defaultCycle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cycleBudgetCents => $composableBuilder(
    column: $table.cycleBudgetCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekStartDay => $composableBuilder(
    column: $table.weekStartDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paydayDayOfMonth => $composableBuilder(
    column: $table.paydayDayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get incomeScheduleType => $composableBuilder(
    column: $table.incomeScheduleType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get incomeScheduleDays => $composableBuilder(
    column: $table.incomeScheduleDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideBalances => $composableBuilder(
    column: $table.hideBalances,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get themeColorValue => $composableBuilder(
    column: $table.themeColorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeModeName => $composableBuilder(
    column: $table.themeModeName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultCycle => $composableBuilder(
    column: $table.defaultCycle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cycleBudgetCents => $composableBuilder(
    column: $table.cycleBudgetCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekStartDay => $composableBuilder(
    column: $table.weekStartDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paydayDayOfMonth => $composableBuilder(
    column: $table.paydayDayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get incomeScheduleType => $composableBuilder(
    column: $table.incomeScheduleType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get incomeScheduleDays => $composableBuilder(
    column: $table.incomeScheduleDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideBalances => $composableBuilder(
    column: $table.hideBalances,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get themeColorValue => $composableBuilder(
    column: $table.themeColorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeModeName => $composableBuilder(
    column: $table.themeModeName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultCycle => $composableBuilder(
    column: $table.defaultCycle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cycleBudgetCents => $composableBuilder(
    column: $table.cycleBudgetCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get weekStartDay => $composableBuilder(
    column: $table.weekStartDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get paydayDayOfMonth => $composableBuilder(
    column: $table.paydayDayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<String> get incomeScheduleType => $composableBuilder(
    column: $table.incomeScheduleType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get incomeScheduleDays => $composableBuilder(
    column: $table.incomeScheduleDays,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hideBalances => $composableBuilder(
    column: $table.hideBalances,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get themeColorValue => $composableBuilder(
    column: $table.themeColorValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themeModeName => $composableBuilder(
    column: $table.themeModeName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$UserProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserProfilesTable,
          UserProfile,
          $$UserProfilesTableFilterComposer,
          $$UserProfilesTableOrderingComposer,
          $$UserProfilesTableAnnotationComposer,
          $$UserProfilesTableCreateCompanionBuilder,
          $$UserProfilesTableUpdateCompanionBuilder,
          (
            UserProfile,
            BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
          ),
          UserProfile,
          PrefetchHooks Function()
        > {
  $$UserProfilesTableTableManager(_$AppDatabase db, $UserProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> defaultCycle = const Value.absent(),
                Value<int> cycleBudgetCents = const Value.absent(),
                Value<int> weekStartDay = const Value.absent(),
                Value<int> paydayDayOfMonth = const Value.absent(),
                Value<String> incomeScheduleType = const Value.absent(),
                Value<String> incomeScheduleDays = const Value.absent(),
                Value<bool> hideBalances = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<int> themeColorValue = const Value.absent(),
                Value<String> themeModeName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => UserProfilesCompanion(
                id: id,
                name: name,
                currencyCode: currencyCode,
                defaultCycle: defaultCycle,
                cycleBudgetCents: cycleBudgetCents,
                weekStartDay: weekStartDay,
                paydayDayOfMonth: paydayDayOfMonth,
                incomeScheduleType: incomeScheduleType,
                incomeScheduleDays: incomeScheduleDays,
                hideBalances: hideBalances,
                onboardingCompleted: onboardingCompleted,
                themeColorValue: themeColorValue,
                themeModeName: themeModeName,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> defaultCycle = const Value.absent(),
                Value<int> cycleBudgetCents = const Value.absent(),
                Value<int> weekStartDay = const Value.absent(),
                Value<int> paydayDayOfMonth = const Value.absent(),
                Value<String> incomeScheduleType = const Value.absent(),
                Value<String> incomeScheduleDays = const Value.absent(),
                Value<bool> hideBalances = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<int> themeColorValue = const Value.absent(),
                Value<String> themeModeName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => UserProfilesCompanion.insert(
                id: id,
                name: name,
                currencyCode: currencyCode,
                defaultCycle: defaultCycle,
                cycleBudgetCents: cycleBudgetCents,
                weekStartDay: weekStartDay,
                paydayDayOfMonth: paydayDayOfMonth,
                incomeScheduleType: incomeScheduleType,
                incomeScheduleDays: incomeScheduleDays,
                hideBalances: hideBalances,
                onboardingCompleted: onboardingCompleted,
                themeColorValue: themeColorValue,
                themeModeName: themeModeName,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserProfilesTable,
      UserProfile,
      $$UserProfilesTableFilterComposer,
      $$UserProfilesTableOrderingComposer,
      $$UserProfilesTableAnnotationComposer,
      $$UserProfilesTableCreateCompanionBuilder,
      $$UserProfilesTableUpdateCompanionBuilder,
      (
        UserProfile,
        BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
      ),
      UserProfile,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> iconKey,
      Value<String> colorKey,
      Value<int> budgetLimitCents,
      Value<String> budgetCycle,
      Value<bool> isRecurring,
      Value<int?> dueDayOfMonth,
      Value<DateTime?> oneTimeDueDate,
      Value<bool> isWatchlisted,
      Value<bool> rolloverEnabled,
      Value<bool> isArchived,
      Value<int> sortOrder,
    });
typedef $$CategoriesTableUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> iconKey,
      Value<String> colorKey,
      Value<int> budgetLimitCents,
      Value<String> budgetCycle,
      Value<bool> isRecurring,
      Value<int?> dueDayOfMonth,
      Value<DateTime?> oneTimeDueDate,
      Value<bool> isWatchlisted,
      Value<bool> rolloverEnabled,
      Value<bool> isArchived,
      Value<int> sortOrder,
    });

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'categories__id__transactions__category_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get budgetLimitCents => $composableBuilder(
    column: $table.budgetLimitCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get budgetCycle => $composableBuilder(
    column: $table.budgetCycle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDayOfMonth => $composableBuilder(
    column: $table.dueDayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get oneTimeDueDate => $composableBuilder(
    column: $table.oneTimeDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isWatchlisted => $composableBuilder(
    column: $table.isWatchlisted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get rolloverEnabled => $composableBuilder(
    column: $table.rolloverEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get budgetLimitCents => $composableBuilder(
    column: $table.budgetLimitCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get budgetCycle => $composableBuilder(
    column: $table.budgetCycle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDayOfMonth => $composableBuilder(
    column: $table.dueDayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get oneTimeDueDate => $composableBuilder(
    column: $table.oneTimeDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isWatchlisted => $composableBuilder(
    column: $table.isWatchlisted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get rolloverEnabled => $composableBuilder(
    column: $table.rolloverEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<String> get colorKey =>
      $composableBuilder(column: $table.colorKey, builder: (column) => column);

  GeneratedColumn<int> get budgetLimitCents => $composableBuilder(
    column: $table.budgetLimitCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get budgetCycle => $composableBuilder(
    column: $table.budgetCycle,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDayOfMonth => $composableBuilder(
    column: $table.dueDayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get oneTimeDueDate => $composableBuilder(
    column: $table.oneTimeDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isWatchlisted => $composableBuilder(
    column: $table.isWatchlisted,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get rolloverEnabled => $composableBuilder(
    column: $table.rolloverEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({bool transactionsRefs})
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<String> colorKey = const Value.absent(),
                Value<int> budgetLimitCents = const Value.absent(),
                Value<String> budgetCycle = const Value.absent(),
                Value<bool> isRecurring = const Value.absent(),
                Value<int?> dueDayOfMonth = const Value.absent(),
                Value<DateTime?> oneTimeDueDate = const Value.absent(),
                Value<bool> isWatchlisted = const Value.absent(),
                Value<bool> rolloverEnabled = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                iconKey: iconKey,
                colorKey: colorKey,
                budgetLimitCents: budgetLimitCents,
                budgetCycle: budgetCycle,
                isRecurring: isRecurring,
                dueDayOfMonth: dueDayOfMonth,
                oneTimeDueDate: oneTimeDueDate,
                isWatchlisted: isWatchlisted,
                rolloverEnabled: rolloverEnabled,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> iconKey = const Value.absent(),
                Value<String> colorKey = const Value.absent(),
                Value<int> budgetLimitCents = const Value.absent(),
                Value<String> budgetCycle = const Value.absent(),
                Value<bool> isRecurring = const Value.absent(),
                Value<int?> dueDayOfMonth = const Value.absent(),
                Value<DateTime?> oneTimeDueDate = const Value.absent(),
                Value<bool> isWatchlisted = const Value.absent(),
                Value<bool> rolloverEnabled = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                iconKey: iconKey,
                colorKey: colorKey,
                budgetLimitCents: budgetLimitCents,
                budgetCycle: budgetCycle,
                isRecurring: isRecurring,
                dueDayOfMonth: dueDayOfMonth,
                oneTimeDueDate: oneTimeDueDate,
                isWatchlisted: isWatchlisted,
                rolloverEnabled: rolloverEnabled,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (transactionsRefs) db.transactions],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionsRefs)
                    await $_getPrefetchedData<
                      Category,
                      $CategoriesTable,
                      Transaction
                    >(
                      currentTable: table,
                      referencedTable: $$CategoriesTableReferences
                          ._transactionsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).transactionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.categoryId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({bool transactionsRefs})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      required int categoryId,
      required int amountCents,
      Value<String> entryType,
      Value<String> note,
      required DateTime occurredAt,
      Value<DateTime> createdAt,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      Value<int> categoryId,
      Value<int> amountCents,
      Value<String> entryType,
      Value<String> note,
      Value<DateTime> occurredAt,
      Value<DateTime> createdAt,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, Transaction> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('transactions__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryType => $composableBuilder(
    column: $table.entryType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryType => $composableBuilder(
    column: $table.entryType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryType =>
      $composableBuilder(column: $table.entryType, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          Transaction,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (Transaction, $$TransactionsTableReferences),
          Transaction,
          PrefetchHooks Function({bool categoryId})
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<String> entryType = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                categoryId: categoryId,
                amountCents: amountCents,
                entryType: entryType,
                note: note,
                occurredAt: occurredAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int categoryId,
                required int amountCents,
                Value<String> entryType = const Value.absent(),
                Value<String> note = const Value.absent(),
                required DateTime occurredAt,
                Value<DateTime> createdAt = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                categoryId: categoryId,
                amountCents: amountCents,
                entryType: entryType,
                note: note,
                occurredAt: occurredAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$TransactionsTableReferences
                                    ._categoryIdTable(db),
                                referencedColumn: $$TransactionsTableReferences
                                    ._categoryIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      Transaction,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (Transaction, $$TransactionsTableReferences),
      Transaction,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$KeepJarsTableCreateCompanionBuilder =
    KeepJarsCompanion Function({
      Value<int> id,
      required String name,
      Value<String> iconKey,
      Value<String> colorKey,
      Value<int> targetCents,
      Value<int> savedCents,
      Value<int> budgetLimitCents,
      Value<String> budgetCycle,
      Value<DateTime?> targetDate,
      Value<DateTime> createdAt,
    });
typedef $$KeepJarsTableUpdateCompanionBuilder =
    KeepJarsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> iconKey,
      Value<String> colorKey,
      Value<int> targetCents,
      Value<int> savedCents,
      Value<int> budgetLimitCents,
      Value<String> budgetCycle,
      Value<DateTime?> targetDate,
      Value<DateTime> createdAt,
    });

final class $$KeepJarsTableReferences
    extends BaseReferences<_$AppDatabase, $KeepJarsTable, KeepJar> {
  $$KeepJarsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$JarEntriesTable, List<JarEntry>>
  _jarEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.jarEntries,
    aliasName: 'keep_jars__id__jar_entries__jar_id',
  );

  $$JarEntriesTableProcessedTableManager get jarEntriesRefs {
    final manager = $$JarEntriesTableTableManager(
      $_db,
      $_db.jarEntries,
    ).filter((f) => f.jarId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_jarEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$KeepJarsTableFilterComposer
    extends Composer<_$AppDatabase, $KeepJarsTable> {
  $$KeepJarsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetCents => $composableBuilder(
    column: $table.targetCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savedCents => $composableBuilder(
    column: $table.savedCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get budgetLimitCents => $composableBuilder(
    column: $table.budgetLimitCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get budgetCycle => $composableBuilder(
    column: $table.budgetCycle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> jarEntriesRefs(
    Expression<bool> Function($$JarEntriesTableFilterComposer f) f,
  ) {
    final $$JarEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.jarEntries,
      getReferencedColumn: (t) => t.jarId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JarEntriesTableFilterComposer(
            $db: $db,
            $table: $db.jarEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KeepJarsTableOrderingComposer
    extends Composer<_$AppDatabase, $KeepJarsTable> {
  $$KeepJarsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetCents => $composableBuilder(
    column: $table.targetCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedCents => $composableBuilder(
    column: $table.savedCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get budgetLimitCents => $composableBuilder(
    column: $table.budgetLimitCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get budgetCycle => $composableBuilder(
    column: $table.budgetCycle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KeepJarsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KeepJarsTable> {
  $$KeepJarsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<String> get colorKey =>
      $composableBuilder(column: $table.colorKey, builder: (column) => column);

  GeneratedColumn<int> get targetCents => $composableBuilder(
    column: $table.targetCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get savedCents => $composableBuilder(
    column: $table.savedCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get budgetLimitCents => $composableBuilder(
    column: $table.budgetLimitCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get budgetCycle => $composableBuilder(
    column: $table.budgetCycle,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> jarEntriesRefs<T extends Object>(
    Expression<T> Function($$JarEntriesTableAnnotationComposer a) f,
  ) {
    final $$JarEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.jarEntries,
      getReferencedColumn: (t) => t.jarId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JarEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.jarEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KeepJarsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KeepJarsTable,
          KeepJar,
          $$KeepJarsTableFilterComposer,
          $$KeepJarsTableOrderingComposer,
          $$KeepJarsTableAnnotationComposer,
          $$KeepJarsTableCreateCompanionBuilder,
          $$KeepJarsTableUpdateCompanionBuilder,
          (KeepJar, $$KeepJarsTableReferences),
          KeepJar,
          PrefetchHooks Function({bool jarEntriesRefs})
        > {
  $$KeepJarsTableTableManager(_$AppDatabase db, $KeepJarsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KeepJarsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KeepJarsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KeepJarsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<String> colorKey = const Value.absent(),
                Value<int> targetCents = const Value.absent(),
                Value<int> savedCents = const Value.absent(),
                Value<int> budgetLimitCents = const Value.absent(),
                Value<String> budgetCycle = const Value.absent(),
                Value<DateTime?> targetDate = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => KeepJarsCompanion(
                id: id,
                name: name,
                iconKey: iconKey,
                colorKey: colorKey,
                targetCents: targetCents,
                savedCents: savedCents,
                budgetLimitCents: budgetLimitCents,
                budgetCycle: budgetCycle,
                targetDate: targetDate,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> iconKey = const Value.absent(),
                Value<String> colorKey = const Value.absent(),
                Value<int> targetCents = const Value.absent(),
                Value<int> savedCents = const Value.absent(),
                Value<int> budgetLimitCents = const Value.absent(),
                Value<String> budgetCycle = const Value.absent(),
                Value<DateTime?> targetDate = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => KeepJarsCompanion.insert(
                id: id,
                name: name,
                iconKey: iconKey,
                colorKey: colorKey,
                targetCents: targetCents,
                savedCents: savedCents,
                budgetLimitCents: budgetLimitCents,
                budgetCycle: budgetCycle,
                targetDate: targetDate,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$KeepJarsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({jarEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (jarEntriesRefs) db.jarEntries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (jarEntriesRefs)
                    await $_getPrefetchedData<
                      KeepJar,
                      $KeepJarsTable,
                      JarEntry
                    >(
                      currentTable: table,
                      referencedTable: $$KeepJarsTableReferences
                          ._jarEntriesRefsTable(db),
                      managerFromTypedResult: (p0) => $$KeepJarsTableReferences(
                        db,
                        table,
                        p0,
                      ).jarEntriesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.jarId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$KeepJarsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KeepJarsTable,
      KeepJar,
      $$KeepJarsTableFilterComposer,
      $$KeepJarsTableOrderingComposer,
      $$KeepJarsTableAnnotationComposer,
      $$KeepJarsTableCreateCompanionBuilder,
      $$KeepJarsTableUpdateCompanionBuilder,
      (KeepJar, $$KeepJarsTableReferences),
      KeepJar,
      PrefetchHooks Function({bool jarEntriesRefs})
    >;
typedef $$JarEntriesTableCreateCompanionBuilder =
    JarEntriesCompanion Function({
      Value<int> id,
      required int jarId,
      required int deltaCents,
      Value<String> reason,
      Value<DateTime> occurredAt,
    });
typedef $$JarEntriesTableUpdateCompanionBuilder =
    JarEntriesCompanion Function({
      Value<int> id,
      Value<int> jarId,
      Value<int> deltaCents,
      Value<String> reason,
      Value<DateTime> occurredAt,
    });

final class $$JarEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $JarEntriesTable, JarEntry> {
  $$JarEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KeepJarsTable _jarIdTable(_$AppDatabase db) =>
      db.keepJars.createAlias('jar_entries__jar_id__keep_jars__id');

  $$KeepJarsTableProcessedTableManager get jarId {
    final $_column = $_itemColumn<int>('jar_id')!;

    final manager = $$KeepJarsTableTableManager(
      $_db,
      $_db.keepJars,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_jarIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$JarEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $JarEntriesTable> {
  $$JarEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deltaCents => $composableBuilder(
    column: $table.deltaCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  $$KeepJarsTableFilterComposer get jarId {
    final $$KeepJarsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jarId,
      referencedTable: $db.keepJars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KeepJarsTableFilterComposer(
            $db: $db,
            $table: $db.keepJars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JarEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $JarEntriesTable> {
  $$JarEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deltaCents => $composableBuilder(
    column: $table.deltaCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$KeepJarsTableOrderingComposer get jarId {
    final $$KeepJarsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jarId,
      referencedTable: $db.keepJars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KeepJarsTableOrderingComposer(
            $db: $db,
            $table: $db.keepJars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JarEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $JarEntriesTable> {
  $$JarEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deltaCents => $composableBuilder(
    column: $table.deltaCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  $$KeepJarsTableAnnotationComposer get jarId {
    final $$KeepJarsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jarId,
      referencedTable: $db.keepJars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KeepJarsTableAnnotationComposer(
            $db: $db,
            $table: $db.keepJars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JarEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JarEntriesTable,
          JarEntry,
          $$JarEntriesTableFilterComposer,
          $$JarEntriesTableOrderingComposer,
          $$JarEntriesTableAnnotationComposer,
          $$JarEntriesTableCreateCompanionBuilder,
          $$JarEntriesTableUpdateCompanionBuilder,
          (JarEntry, $$JarEntriesTableReferences),
          JarEntry,
          PrefetchHooks Function({bool jarId})
        > {
  $$JarEntriesTableTableManager(_$AppDatabase db, $JarEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JarEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JarEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JarEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> jarId = const Value.absent(),
                Value<int> deltaCents = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
              }) => JarEntriesCompanion(
                id: id,
                jarId: jarId,
                deltaCents: deltaCents,
                reason: reason,
                occurredAt: occurredAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int jarId,
                required int deltaCents,
                Value<String> reason = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
              }) => JarEntriesCompanion.insert(
                id: id,
                jarId: jarId,
                deltaCents: deltaCents,
                reason: reason,
                occurredAt: occurredAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$JarEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({jarId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (jarId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.jarId,
                                referencedTable: $$JarEntriesTableReferences
                                    ._jarIdTable(db),
                                referencedColumn: $$JarEntriesTableReferences
                                    ._jarIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$JarEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JarEntriesTable,
      JarEntry,
      $$JarEntriesTableFilterComposer,
      $$JarEntriesTableOrderingComposer,
      $$JarEntriesTableAnnotationComposer,
      $$JarEntriesTableCreateCompanionBuilder,
      $$JarEntriesTableUpdateCompanionBuilder,
      (JarEntry, $$JarEntriesTableReferences),
      JarEntry,
      PrefetchHooks Function({bool jarId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UserProfilesTableTableManager get userProfiles =>
      $$UserProfilesTableTableManager(_db, _db.userProfiles);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$KeepJarsTableTableManager get keepJars =>
      $$KeepJarsTableTableManager(_db, _db.keepJars);
  $$JarEntriesTableTableManager get jarEntries =>
      $$JarEntriesTableTableManager(_db, _db.jarEntries);
}
