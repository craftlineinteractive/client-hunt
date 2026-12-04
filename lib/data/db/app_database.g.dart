// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LeadsTable extends Leads with TableInfo<$LeadsTable, LeadRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LeadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _areaMeta = const VerificationMeta('area');
  @override
  late final GeneratedColumn<String> area = GeneratedColumn<String>(
    'area',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _countryMeta = const VerificationMeta(
    'country',
  );
  @override
  late final GeneratedColumn<String> country = GeneratedColumn<String>(
    'country',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('India'),
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _websiteMeta = const VerificationMeta(
    'website',
  );
  @override
  late final GeneratedColumn<String> website = GeneratedColumn<String>(
    'website',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewCountMeta = const VerificationMeta(
    'reviewCount',
  );
  @override
  late final GeneratedColumn<int> reviewCount = GeneratedColumn<int>(
    'review_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isOpenNowMeta = const VerificationMeta(
    'isOpenNow',
  );
  @override
  late final GeneratedColumn<bool> isOpenNow = GeneratedColumn<bool>(
    'is_open_now',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_open_now" IN (0, 1))',
    ),
  );
  static const VerificationMeta _openingHoursMeta = const VerificationMeta(
    'openingHours',
  );
  @override
  late final GeneratedColumn<String> openingHours = GeneratedColumn<String>(
    'opening_hours',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confidenceScoreMeta = const VerificationMeta(
    'confidenceScore',
  );
  @override
  late final GeneratedColumn<int> confidenceScore = GeneratedColumn<int>(
    'confidence_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _discoveredAtMeta = const VerificationMeta(
    'discoveredAt',
  );
  @override
  late final GeneratedColumn<int> discoveredAt = GeneratedColumn<int>(
    'discovered_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isSavedMeta = const VerificationMeta(
    'isSaved',
  );
  @override
  late final GeneratedColumn<bool> isSaved = GeneratedColumn<bool>(
    'is_saved',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_saved" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<int> savedAt = GeneratedColumn<int>(
    'saved_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _reminderAtMeta = const VerificationMeta(
    'reminderAt',
  );
  @override
  late final GeneratedColumn<int> reminderAt = GeneratedColumn<int>(
    'reminder_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _signatureMeta = const VerificationMeta(
    'signature',
  );
  @override
  late final GeneratedColumn<String> signature = GeneratedColumn<String>(
    'signature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _searchDigitsMeta = const VerificationMeta(
    'searchDigits',
  );
  @override
  late final GeneratedColumn<String> searchDigits = GeneratedColumn<String>(
    'search_digits',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameFoldMeta = const VerificationMeta(
    'nameFold',
  );
  @override
  late final GeneratedColumn<String> nameFold = GeneratedColumn<String>(
    'name_fold',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    address,
    area,
    city,
    state,
    country,
    latitude,
    longitude,
    website,
    rating,
    reviewCount,
    isOpenNow,
    openingHours,
    confidenceScore,
    discoveredAt,
    isSaved,
    savedAt,
    status,
    note,
    reminderAt,
    signature,
    searchText,
    searchDigits,
    nameFold,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'leads';
  @override
  VerificationContext validateIntegrity(
    Insertable<LeadRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('area')) {
      context.handle(
        _areaMeta,
        area.isAcceptableOrUnknown(data['area']!, _areaMeta),
      );
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('country')) {
      context.handle(
        _countryMeta,
        country.isAcceptableOrUnknown(data['country']!, _countryMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('website')) {
      context.handle(
        _websiteMeta,
        website.isAcceptableOrUnknown(data['website']!, _websiteMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('review_count')) {
      context.handle(
        _reviewCountMeta,
        reviewCount.isAcceptableOrUnknown(
          data['review_count']!,
          _reviewCountMeta,
        ),
      );
    }
    if (data.containsKey('is_open_now')) {
      context.handle(
        _isOpenNowMeta,
        isOpenNow.isAcceptableOrUnknown(data['is_open_now']!, _isOpenNowMeta),
      );
    }
    if (data.containsKey('opening_hours')) {
      context.handle(
        _openingHoursMeta,
        openingHours.isAcceptableOrUnknown(
          data['opening_hours']!,
          _openingHoursMeta,
        ),
      );
    }
    if (data.containsKey('confidence_score')) {
      context.handle(
        _confidenceScoreMeta,
        confidenceScore.isAcceptableOrUnknown(
          data['confidence_score']!,
          _confidenceScoreMeta,
        ),
      );
    }
    if (data.containsKey('discovered_at')) {
      context.handle(
        _discoveredAtMeta,
        discoveredAt.isAcceptableOrUnknown(
          data['discovered_at']!,
          _discoveredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discoveredAtMeta);
    }
    if (data.containsKey('is_saved')) {
      context.handle(
        _isSavedMeta,
        isSaved.isAcceptableOrUnknown(data['is_saved']!, _isSavedMeta),
      );
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('reminder_at')) {
      context.handle(
        _reminderAtMeta,
        reminderAt.isAcceptableOrUnknown(data['reminder_at']!, _reminderAtMeta),
      );
    }
    if (data.containsKey('signature')) {
      context.handle(
        _signatureMeta,
        signature.isAcceptableOrUnknown(data['signature']!, _signatureMeta),
      );
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    }
    if (data.containsKey('search_digits')) {
      context.handle(
        _searchDigitsMeta,
        searchDigits.isAcceptableOrUnknown(
          data['search_digits']!,
          _searchDigitsMeta,
        ),
      );
    }
    if (data.containsKey('name_fold')) {
      context.handle(
        _nameFoldMeta,
        nameFold.isAcceptableOrUnknown(data['name_fold']!, _nameFoldMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LeadRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LeadRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      area: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}area'],
      )!,
      city: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      country: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      website: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}website'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      reviewCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}review_count'],
      ),
      isOpenNow: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_open_now'],
      ),
      openingHours: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opening_hours'],
      ),
      confidenceScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confidence_score'],
      )!,
      discoveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discovered_at'],
      )!,
      isSaved: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_saved'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}saved_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      reminderAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_at'],
      ),
      signature: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signature'],
      )!,
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      )!,
      searchDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_digits'],
      )!,
      nameFold: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_fold'],
      )!,
    );
  }

  @override
  $LeadsTable createAlias(String alias) {
    return $LeadsTable(attachedDatabase, alias);
  }
}

class LeadRow extends DataClass implements Insertable<LeadRow> {
  final String id;
  final String name;
  final String category;
  final String address;
  final String area;
  final String city;
  final String state;
  final String country;
  final double? latitude;
  final double? longitude;
  final String? website;
  final double? rating;
  final int? reviewCount;
  final bool? isOpenNow;
  final String? openingHours;
  final int confidenceScore;
  final int discoveredAt;
  final bool isSaved;
  final int? savedAt;

  /// `LeadStatus.index`.
  final int status;
  final String note;

  /// Follow-up time; nullable, so filtered and sorted with NULLs last.
  final int? reminderAt;

  /// `LeadSignature.of(lead)`, indexed for the `skipSaved` check.
  final String signature;

  /// Folded haystack for text search; built by `LeadSearchText`.
  final String searchText;

  /// Only the digits of the same haystack, for phone queries.
  final String searchDigits;

  /// Folded name, so SQL name sorting matches the engine's `foldText(name)`.
  final String nameFold;
  const LeadRow({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.area,
    required this.city,
    required this.state,
    required this.country,
    this.latitude,
    this.longitude,
    this.website,
    this.rating,
    this.reviewCount,
    this.isOpenNow,
    this.openingHours,
    required this.confidenceScore,
    required this.discoveredAt,
    required this.isSaved,
    this.savedAt,
    required this.status,
    required this.note,
    this.reminderAt,
    required this.signature,
    required this.searchText,
    required this.searchDigits,
    required this.nameFold,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['address'] = Variable<String>(address);
    map['area'] = Variable<String>(area);
    map['city'] = Variable<String>(city);
    map['state'] = Variable<String>(state);
    map['country'] = Variable<String>(country);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || website != null) {
      map['website'] = Variable<String>(website);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    if (!nullToAbsent || reviewCount != null) {
      map['review_count'] = Variable<int>(reviewCount);
    }
    if (!nullToAbsent || isOpenNow != null) {
      map['is_open_now'] = Variable<bool>(isOpenNow);
    }
    if (!nullToAbsent || openingHours != null) {
      map['opening_hours'] = Variable<String>(openingHours);
    }
    map['confidence_score'] = Variable<int>(confidenceScore);
    map['discovered_at'] = Variable<int>(discoveredAt);
    map['is_saved'] = Variable<bool>(isSaved);
    if (!nullToAbsent || savedAt != null) {
      map['saved_at'] = Variable<int>(savedAt);
    }
    map['status'] = Variable<int>(status);
    map['note'] = Variable<String>(note);
    if (!nullToAbsent || reminderAt != null) {
      map['reminder_at'] = Variable<int>(reminderAt);
    }
    map['signature'] = Variable<String>(signature);
    map['search_text'] = Variable<String>(searchText);
    map['search_digits'] = Variable<String>(searchDigits);
    map['name_fold'] = Variable<String>(nameFold);
    return map;
  }

  LeadsCompanion toCompanion(bool nullToAbsent) {
    return LeadsCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      address: Value(address),
      area: Value(area),
      city: Value(city),
      state: Value(state),
      country: Value(country),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      website: website == null && nullToAbsent
          ? const Value.absent()
          : Value(website),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      reviewCount: reviewCount == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewCount),
      isOpenNow: isOpenNow == null && nullToAbsent
          ? const Value.absent()
          : Value(isOpenNow),
      openingHours: openingHours == null && nullToAbsent
          ? const Value.absent()
          : Value(openingHours),
      confidenceScore: Value(confidenceScore),
      discoveredAt: Value(discoveredAt),
      isSaved: Value(isSaved),
      savedAt: savedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(savedAt),
      status: Value(status),
      note: Value(note),
      reminderAt: reminderAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderAt),
      signature: Value(signature),
      searchText: Value(searchText),
      searchDigits: Value(searchDigits),
      nameFold: Value(nameFold),
    );
  }

  factory LeadRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LeadRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      address: serializer.fromJson<String>(json['address']),
      area: serializer.fromJson<String>(json['area']),
      city: serializer.fromJson<String>(json['city']),
      state: serializer.fromJson<String>(json['state']),
      country: serializer.fromJson<String>(json['country']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      website: serializer.fromJson<String?>(json['website']),
      rating: serializer.fromJson<double?>(json['rating']),
      reviewCount: serializer.fromJson<int?>(json['reviewCount']),
      isOpenNow: serializer.fromJson<bool?>(json['isOpenNow']),
      openingHours: serializer.fromJson<String?>(json['openingHours']),
      confidenceScore: serializer.fromJson<int>(json['confidenceScore']),
      discoveredAt: serializer.fromJson<int>(json['discoveredAt']),
      isSaved: serializer.fromJson<bool>(json['isSaved']),
      savedAt: serializer.fromJson<int?>(json['savedAt']),
      status: serializer.fromJson<int>(json['status']),
      note: serializer.fromJson<String>(json['note']),
      reminderAt: serializer.fromJson<int?>(json['reminderAt']),
      signature: serializer.fromJson<String>(json['signature']),
      searchText: serializer.fromJson<String>(json['searchText']),
      searchDigits: serializer.fromJson<String>(json['searchDigits']),
      nameFold: serializer.fromJson<String>(json['nameFold']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'address': serializer.toJson<String>(address),
      'area': serializer.toJson<String>(area),
      'city': serializer.toJson<String>(city),
      'state': serializer.toJson<String>(state),
      'country': serializer.toJson<String>(country),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'website': serializer.toJson<String?>(website),
      'rating': serializer.toJson<double?>(rating),
      'reviewCount': serializer.toJson<int?>(reviewCount),
      'isOpenNow': serializer.toJson<bool?>(isOpenNow),
      'openingHours': serializer.toJson<String?>(openingHours),
      'confidenceScore': serializer.toJson<int>(confidenceScore),
      'discoveredAt': serializer.toJson<int>(discoveredAt),
      'isSaved': serializer.toJson<bool>(isSaved),
      'savedAt': serializer.toJson<int?>(savedAt),
      'status': serializer.toJson<int>(status),
      'note': serializer.toJson<String>(note),
      'reminderAt': serializer.toJson<int?>(reminderAt),
      'signature': serializer.toJson<String>(signature),
      'searchText': serializer.toJson<String>(searchText),
      'searchDigits': serializer.toJson<String>(searchDigits),
      'nameFold': serializer.toJson<String>(nameFold),
    };
  }

  LeadRow copyWith({
    String? id,
    String? name,
    String? category,
    String? address,
    String? area,
    String? city,
    String? state,
    String? country,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> website = const Value.absent(),
    Value<double?> rating = const Value.absent(),
    Value<int?> reviewCount = const Value.absent(),
    Value<bool?> isOpenNow = const Value.absent(),
    Value<String?> openingHours = const Value.absent(),
    int? confidenceScore,
    int? discoveredAt,
    bool? isSaved,
    Value<int?> savedAt = const Value.absent(),
    int? status,
    String? note,
    Value<int?> reminderAt = const Value.absent(),
    String? signature,
    String? searchText,
    String? searchDigits,
    String? nameFold,
  }) => LeadRow(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    address: address ?? this.address,
    area: area ?? this.area,
    city: city ?? this.city,
    state: state ?? this.state,
    country: country ?? this.country,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    website: website.present ? website.value : this.website,
    rating: rating.present ? rating.value : this.rating,
    reviewCount: reviewCount.present ? reviewCount.value : this.reviewCount,
    isOpenNow: isOpenNow.present ? isOpenNow.value : this.isOpenNow,
    openingHours: openingHours.present ? openingHours.value : this.openingHours,
    confidenceScore: confidenceScore ?? this.confidenceScore,
    discoveredAt: discoveredAt ?? this.discoveredAt,
    isSaved: isSaved ?? this.isSaved,
    savedAt: savedAt.present ? savedAt.value : this.savedAt,
    status: status ?? this.status,
    note: note ?? this.note,
    reminderAt: reminderAt.present ? reminderAt.value : this.reminderAt,
    signature: signature ?? this.signature,
    searchText: searchText ?? this.searchText,
    searchDigits: searchDigits ?? this.searchDigits,
    nameFold: nameFold ?? this.nameFold,
  );
  LeadRow copyWithCompanion(LeadsCompanion data) {
    return LeadRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      address: data.address.present ? data.address.value : this.address,
      area: data.area.present ? data.area.value : this.area,
      city: data.city.present ? data.city.value : this.city,
      state: data.state.present ? data.state.value : this.state,
      country: data.country.present ? data.country.value : this.country,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      website: data.website.present ? data.website.value : this.website,
      rating: data.rating.present ? data.rating.value : this.rating,
      reviewCount: data.reviewCount.present
          ? data.reviewCount.value
          : this.reviewCount,
      isOpenNow: data.isOpenNow.present ? data.isOpenNow.value : this.isOpenNow,
      openingHours: data.openingHours.present
          ? data.openingHours.value
          : this.openingHours,
      confidenceScore: data.confidenceScore.present
          ? data.confidenceScore.value
          : this.confidenceScore,
      discoveredAt: data.discoveredAt.present
          ? data.discoveredAt.value
          : this.discoveredAt,
      isSaved: data.isSaved.present ? data.isSaved.value : this.isSaved,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
      status: data.status.present ? data.status.value : this.status,
      note: data.note.present ? data.note.value : this.note,
      reminderAt: data.reminderAt.present
          ? data.reminderAt.value
          : this.reminderAt,
      signature: data.signature.present ? data.signature.value : this.signature,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      searchDigits: data.searchDigits.present
          ? data.searchDigits.value
          : this.searchDigits,
      nameFold: data.nameFold.present ? data.nameFold.value : this.nameFold,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LeadRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('address: $address, ')
          ..write('area: $area, ')
          ..write('city: $city, ')
          ..write('state: $state, ')
          ..write('country: $country, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('website: $website, ')
          ..write('rating: $rating, ')
          ..write('reviewCount: $reviewCount, ')
          ..write('isOpenNow: $isOpenNow, ')
          ..write('openingHours: $openingHours, ')
          ..write('confidenceScore: $confidenceScore, ')
          ..write('discoveredAt: $discoveredAt, ')
          ..write('isSaved: $isSaved, ')
          ..write('savedAt: $savedAt, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('reminderAt: $reminderAt, ')
          ..write('signature: $signature, ')
          ..write('searchText: $searchText, ')
          ..write('searchDigits: $searchDigits, ')
          ..write('nameFold: $nameFold')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    category,
    address,
    area,
    city,
    state,
    country,
    latitude,
    longitude,
    website,
    rating,
    reviewCount,
    isOpenNow,
    openingHours,
    confidenceScore,
    discoveredAt,
    isSaved,
    savedAt,
    status,
    note,
    reminderAt,
    signature,
    searchText,
    searchDigits,
    nameFold,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LeadRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.address == this.address &&
          other.area == this.area &&
          other.city == this.city &&
          other.state == this.state &&
          other.country == this.country &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.website == this.website &&
          other.rating == this.rating &&
          other.reviewCount == this.reviewCount &&
          other.isOpenNow == this.isOpenNow &&
          other.openingHours == this.openingHours &&
          other.confidenceScore == this.confidenceScore &&
          other.discoveredAt == this.discoveredAt &&
          other.isSaved == this.isSaved &&
          other.savedAt == this.savedAt &&
          other.status == this.status &&
          other.note == this.note &&
          other.reminderAt == this.reminderAt &&
          other.signature == this.signature &&
          other.searchText == this.searchText &&
          other.searchDigits == this.searchDigits &&
          other.nameFold == this.nameFold);
}

class LeadsCompanion extends UpdateCompanion<LeadRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> category;
  final Value<String> address;
  final Value<String> area;
  final Value<String> city;
  final Value<String> state;
  final Value<String> country;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> website;
  final Value<double?> rating;
  final Value<int?> reviewCount;
  final Value<bool?> isOpenNow;
  final Value<String?> openingHours;
  final Value<int> confidenceScore;
  final Value<int> discoveredAt;
  final Value<bool> isSaved;
  final Value<int?> savedAt;
  final Value<int> status;
  final Value<String> note;
  final Value<int?> reminderAt;
  final Value<String> signature;
  final Value<String> searchText;
  final Value<String> searchDigits;
  final Value<String> nameFold;
  final Value<int> rowid;
  const LeadsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.address = const Value.absent(),
    this.area = const Value.absent(),
    this.city = const Value.absent(),
    this.state = const Value.absent(),
    this.country = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.website = const Value.absent(),
    this.rating = const Value.absent(),
    this.reviewCount = const Value.absent(),
    this.isOpenNow = const Value.absent(),
    this.openingHours = const Value.absent(),
    this.confidenceScore = const Value.absent(),
    this.discoveredAt = const Value.absent(),
    this.isSaved = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.note = const Value.absent(),
    this.reminderAt = const Value.absent(),
    this.signature = const Value.absent(),
    this.searchText = const Value.absent(),
    this.searchDigits = const Value.absent(),
    this.nameFold = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LeadsCompanion.insert({
    required String id,
    required String name,
    this.category = const Value.absent(),
    this.address = const Value.absent(),
    this.area = const Value.absent(),
    this.city = const Value.absent(),
    this.state = const Value.absent(),
    this.country = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.website = const Value.absent(),
    this.rating = const Value.absent(),
    this.reviewCount = const Value.absent(),
    this.isOpenNow = const Value.absent(),
    this.openingHours = const Value.absent(),
    this.confidenceScore = const Value.absent(),
    required int discoveredAt,
    this.isSaved = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.note = const Value.absent(),
    this.reminderAt = const Value.absent(),
    this.signature = const Value.absent(),
    this.searchText = const Value.absent(),
    this.searchDigits = const Value.absent(),
    this.nameFold = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       discoveredAt = Value(discoveredAt);
  static Insertable<LeadRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? address,
    Expression<String>? area,
    Expression<String>? city,
    Expression<String>? state,
    Expression<String>? country,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? website,
    Expression<double>? rating,
    Expression<int>? reviewCount,
    Expression<bool>? isOpenNow,
    Expression<String>? openingHours,
    Expression<int>? confidenceScore,
    Expression<int>? discoveredAt,
    Expression<bool>? isSaved,
    Expression<int>? savedAt,
    Expression<int>? status,
    Expression<String>? note,
    Expression<int>? reminderAt,
    Expression<String>? signature,
    Expression<String>? searchText,
    Expression<String>? searchDigits,
    Expression<String>? nameFold,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (address != null) 'address': address,
      if (area != null) 'area': area,
      if (city != null) 'city': city,
      if (state != null) 'state': state,
      if (country != null) 'country': country,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (website != null) 'website': website,
      if (rating != null) 'rating': rating,
      if (reviewCount != null) 'review_count': reviewCount,
      if (isOpenNow != null) 'is_open_now': isOpenNow,
      if (openingHours != null) 'opening_hours': openingHours,
      if (confidenceScore != null) 'confidence_score': confidenceScore,
      if (discoveredAt != null) 'discovered_at': discoveredAt,
      if (isSaved != null) 'is_saved': isSaved,
      if (savedAt != null) 'saved_at': savedAt,
      if (status != null) 'status': status,
      if (note != null) 'note': note,
      if (reminderAt != null) 'reminder_at': reminderAt,
      if (signature != null) 'signature': signature,
      if (searchText != null) 'search_text': searchText,
      if (searchDigits != null) 'search_digits': searchDigits,
      if (nameFold != null) 'name_fold': nameFold,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LeadsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? category,
    Value<String>? address,
    Value<String>? area,
    Value<String>? city,
    Value<String>? state,
    Value<String>? country,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? website,
    Value<double?>? rating,
    Value<int?>? reviewCount,
    Value<bool?>? isOpenNow,
    Value<String?>? openingHours,
    Value<int>? confidenceScore,
    Value<int>? discoveredAt,
    Value<bool>? isSaved,
    Value<int?>? savedAt,
    Value<int>? status,
    Value<String>? note,
    Value<int?>? reminderAt,
    Value<String>? signature,
    Value<String>? searchText,
    Value<String>? searchDigits,
    Value<String>? nameFold,
    Value<int>? rowid,
  }) {
    return LeadsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      address: address ?? this.address,
      area: area ?? this.area,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      website: website ?? this.website,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isOpenNow: isOpenNow ?? this.isOpenNow,
      openingHours: openingHours ?? this.openingHours,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      discoveredAt: discoveredAt ?? this.discoveredAt,
      isSaved: isSaved ?? this.isSaved,
      savedAt: savedAt ?? this.savedAt,
      status: status ?? this.status,
      note: note ?? this.note,
      reminderAt: reminderAt ?? this.reminderAt,
      signature: signature ?? this.signature,
      searchText: searchText ?? this.searchText,
      searchDigits: searchDigits ?? this.searchDigits,
      nameFold: nameFold ?? this.nameFold,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (area.present) {
      map['area'] = Variable<String>(area.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (country.present) {
      map['country'] = Variable<String>(country.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (website.present) {
      map['website'] = Variable<String>(website.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (reviewCount.present) {
      map['review_count'] = Variable<int>(reviewCount.value);
    }
    if (isOpenNow.present) {
      map['is_open_now'] = Variable<bool>(isOpenNow.value);
    }
    if (openingHours.present) {
      map['opening_hours'] = Variable<String>(openingHours.value);
    }
    if (confidenceScore.present) {
      map['confidence_score'] = Variable<int>(confidenceScore.value);
    }
    if (discoveredAt.present) {
      map['discovered_at'] = Variable<int>(discoveredAt.value);
    }
    if (isSaved.present) {
      map['is_saved'] = Variable<bool>(isSaved.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(savedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (reminderAt.present) {
      map['reminder_at'] = Variable<int>(reminderAt.value);
    }
    if (signature.present) {
      map['signature'] = Variable<String>(signature.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (searchDigits.present) {
      map['search_digits'] = Variable<String>(searchDigits.value);
    }
    if (nameFold.present) {
      map['name_fold'] = Variable<String>(nameFold.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LeadsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('address: $address, ')
          ..write('area: $area, ')
          ..write('city: $city, ')
          ..write('state: $state, ')
          ..write('country: $country, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('website: $website, ')
          ..write('rating: $rating, ')
          ..write('reviewCount: $reviewCount, ')
          ..write('isOpenNow: $isOpenNow, ')
          ..write('openingHours: $openingHours, ')
          ..write('confidenceScore: $confidenceScore, ')
          ..write('discoveredAt: $discoveredAt, ')
          ..write('isSaved: $isSaved, ')
          ..write('savedAt: $savedAt, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('reminderAt: $reminderAt, ')
          ..write('signature: $signature, ')
          ..write('searchText: $searchText, ')
          ..write('searchDigits: $searchDigits, ')
          ..write('nameFold: $nameFold, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ContactPointsTable extends ContactPoints
    with TableInfo<$ContactPointsTable, ContactRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContactPointsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _leadIdMeta = const VerificationMeta('leadId');
  @override
  late final GeneratedColumn<String> leadId = GeneratedColumn<String>(
    'lead_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES leads (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeLabelMeta = const VerificationMeta(
    'typeLabel',
  );
  @override
  late final GeneratedColumn<String> typeLabel = GeneratedColumn<String>(
    'type_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _phoneKindMeta = const VerificationMeta(
    'phoneKind',
  );
  @override
  late final GeneratedColumn<int> phoneKind = GeneratedColumn<int>(
    'phone_kind',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emailRoleBasedMeta = const VerificationMeta(
    'emailRoleBased',
  );
  @override
  late final GeneratedColumn<bool> emailRoleBased = GeneratedColumn<bool>(
    'email_role_based',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("email_role_based" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _emailDisposableMeta = const VerificationMeta(
    'emailDisposable',
  );
  @override
  late final GeneratedColumn<bool> emailDisposable = GeneratedColumn<bool>(
    'email_disposable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("email_disposable" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _emailDomainHasMxMeta = const VerificationMeta(
    'emailDomainHasMx',
  );
  @override
  late final GeneratedColumn<bool> emailDomainHasMx = GeneratedColumn<bool>(
    'email_domain_has_mx',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("email_domain_has_mx" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _emailMatchesWebsiteDomainMeta =
      const VerificationMeta('emailMatchesWebsiteDomain');
  @override
  late final GeneratedColumn<bool> emailMatchesWebsiteDomain =
      GeneratedColumn<bool>(
        'email_matches_website_domain',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("email_matches_website_domain" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _foundOnUrlMeta = const VerificationMeta(
    'foundOnUrl',
  );
  @override
  late final GeneratedColumn<String> foundOnUrl = GeneratedColumn<String>(
    'found_on_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _foundAtMeta = const VerificationMeta(
    'foundAt',
  );
  @override
  late final GeneratedColumn<int> foundAt = GeneratedColumn<int>(
    'found_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPrimaryMeta = const VerificationMeta(
    'isPrimary',
  );
  @override
  late final GeneratedColumn<bool> isPrimary = GeneratedColumn<bool>(
    'is_primary',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_primary" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    leadId,
    kind,
    value,
    typeLabel,
    phoneKind,
    emailRoleBased,
    emailDisposable,
    emailDomainHasMx,
    emailMatchesWebsiteDomain,
    status,
    confidence,
    foundOnUrl,
    foundAt,
    isPrimary,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'contact_points';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContactRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('lead_id')) {
      context.handle(
        _leadIdMeta,
        leadId.isAcceptableOrUnknown(data['lead_id']!, _leadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_leadIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('type_label')) {
      context.handle(
        _typeLabelMeta,
        typeLabel.isAcceptableOrUnknown(data['type_label']!, _typeLabelMeta),
      );
    }
    if (data.containsKey('phone_kind')) {
      context.handle(
        _phoneKindMeta,
        phoneKind.isAcceptableOrUnknown(data['phone_kind']!, _phoneKindMeta),
      );
    }
    if (data.containsKey('email_role_based')) {
      context.handle(
        _emailRoleBasedMeta,
        emailRoleBased.isAcceptableOrUnknown(
          data['email_role_based']!,
          _emailRoleBasedMeta,
        ),
      );
    }
    if (data.containsKey('email_disposable')) {
      context.handle(
        _emailDisposableMeta,
        emailDisposable.isAcceptableOrUnknown(
          data['email_disposable']!,
          _emailDisposableMeta,
        ),
      );
    }
    if (data.containsKey('email_domain_has_mx')) {
      context.handle(
        _emailDomainHasMxMeta,
        emailDomainHasMx.isAcceptableOrUnknown(
          data['email_domain_has_mx']!,
          _emailDomainHasMxMeta,
        ),
      );
    }
    if (data.containsKey('email_matches_website_domain')) {
      context.handle(
        _emailMatchesWebsiteDomainMeta,
        emailMatchesWebsiteDomain.isAcceptableOrUnknown(
          data['email_matches_website_domain']!,
          _emailMatchesWebsiteDomainMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('found_on_url')) {
      context.handle(
        _foundOnUrlMeta,
        foundOnUrl.isAcceptableOrUnknown(
          data['found_on_url']!,
          _foundOnUrlMeta,
        ),
      );
    }
    if (data.containsKey('found_at')) {
      context.handle(
        _foundAtMeta,
        foundAt.isAcceptableOrUnknown(data['found_at']!, _foundAtMeta),
      );
    }
    if (data.containsKey('is_primary')) {
      context.handle(
        _isPrimaryMeta,
        isPrimary.isAcceptableOrUnknown(data['is_primary']!, _isPrimaryMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ContactRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContactRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      leadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lead_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      typeLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type_label'],
      )!,
      phoneKind: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}phone_kind'],
      ),
      emailRoleBased: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}email_role_based'],
      )!,
      emailDisposable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}email_disposable'],
      )!,
      emailDomainHasMx: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}email_domain_has_mx'],
      )!,
      emailMatchesWebsiteDomain: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}email_matches_website_domain'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      foundOnUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}found_on_url'],
      ),
      foundAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}found_at'],
      ),
      isPrimary: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_primary'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $ContactPointsTable createAlias(String alias) {
    return $ContactPointsTable(attachedDatabase, alias);
  }
}

class ContactRow extends DataClass implements Insertable<ContactRow> {
  final int id;
  final String leadId;

  /// `'phone'` or `'email'`.
  final String kind;
  final String value;
  final String typeLabel;

  /// `PhoneKind.index` for phone rows; null for emails.
  final int? phoneKind;

  /// Email-only flags.
  final bool emailRoleBased;
  final bool emailDisposable;
  final bool emailDomainHasMx;
  final bool emailMatchesWebsiteDomain;

  /// `ValidationStatus.index`.
  final int status;
  final double confidence;
  final String? foundOnUrl;
  final int? foundAt;
  final bool isPrimary;

  /// Keeps discovery order, which the UI shows.
  final int position;
  const ContactRow({
    required this.id,
    required this.leadId,
    required this.kind,
    required this.value,
    required this.typeLabel,
    this.phoneKind,
    required this.emailRoleBased,
    required this.emailDisposable,
    required this.emailDomainHasMx,
    required this.emailMatchesWebsiteDomain,
    required this.status,
    required this.confidence,
    this.foundOnUrl,
    this.foundAt,
    required this.isPrimary,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['lead_id'] = Variable<String>(leadId);
    map['kind'] = Variable<String>(kind);
    map['value'] = Variable<String>(value);
    map['type_label'] = Variable<String>(typeLabel);
    if (!nullToAbsent || phoneKind != null) {
      map['phone_kind'] = Variable<int>(phoneKind);
    }
    map['email_role_based'] = Variable<bool>(emailRoleBased);
    map['email_disposable'] = Variable<bool>(emailDisposable);
    map['email_domain_has_mx'] = Variable<bool>(emailDomainHasMx);
    map['email_matches_website_domain'] = Variable<bool>(
      emailMatchesWebsiteDomain,
    );
    map['status'] = Variable<int>(status);
    map['confidence'] = Variable<double>(confidence);
    if (!nullToAbsent || foundOnUrl != null) {
      map['found_on_url'] = Variable<String>(foundOnUrl);
    }
    if (!nullToAbsent || foundAt != null) {
      map['found_at'] = Variable<int>(foundAt);
    }
    map['is_primary'] = Variable<bool>(isPrimary);
    map['position'] = Variable<int>(position);
    return map;
  }

  ContactPointsCompanion toCompanion(bool nullToAbsent) {
    return ContactPointsCompanion(
      id: Value(id),
      leadId: Value(leadId),
      kind: Value(kind),
      value: Value(value),
      typeLabel: Value(typeLabel),
      phoneKind: phoneKind == null && nullToAbsent
          ? const Value.absent()
          : Value(phoneKind),
      emailRoleBased: Value(emailRoleBased),
      emailDisposable: Value(emailDisposable),
      emailDomainHasMx: Value(emailDomainHasMx),
      emailMatchesWebsiteDomain: Value(emailMatchesWebsiteDomain),
      status: Value(status),
      confidence: Value(confidence),
      foundOnUrl: foundOnUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(foundOnUrl),
      foundAt: foundAt == null && nullToAbsent
          ? const Value.absent()
          : Value(foundAt),
      isPrimary: Value(isPrimary),
      position: Value(position),
    );
  }

  factory ContactRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContactRow(
      id: serializer.fromJson<int>(json['id']),
      leadId: serializer.fromJson<String>(json['leadId']),
      kind: serializer.fromJson<String>(json['kind']),
      value: serializer.fromJson<String>(json['value']),
      typeLabel: serializer.fromJson<String>(json['typeLabel']),
      phoneKind: serializer.fromJson<int?>(json['phoneKind']),
      emailRoleBased: serializer.fromJson<bool>(json['emailRoleBased']),
      emailDisposable: serializer.fromJson<bool>(json['emailDisposable']),
      emailDomainHasMx: serializer.fromJson<bool>(json['emailDomainHasMx']),
      emailMatchesWebsiteDomain: serializer.fromJson<bool>(
        json['emailMatchesWebsiteDomain'],
      ),
      status: serializer.fromJson<int>(json['status']),
      confidence: serializer.fromJson<double>(json['confidence']),
      foundOnUrl: serializer.fromJson<String?>(json['foundOnUrl']),
      foundAt: serializer.fromJson<int?>(json['foundAt']),
      isPrimary: serializer.fromJson<bool>(json['isPrimary']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'leadId': serializer.toJson<String>(leadId),
      'kind': serializer.toJson<String>(kind),
      'value': serializer.toJson<String>(value),
      'typeLabel': serializer.toJson<String>(typeLabel),
      'phoneKind': serializer.toJson<int?>(phoneKind),
      'emailRoleBased': serializer.toJson<bool>(emailRoleBased),
      'emailDisposable': serializer.toJson<bool>(emailDisposable),
      'emailDomainHasMx': serializer.toJson<bool>(emailDomainHasMx),
      'emailMatchesWebsiteDomain': serializer.toJson<bool>(
        emailMatchesWebsiteDomain,
      ),
      'status': serializer.toJson<int>(status),
      'confidence': serializer.toJson<double>(confidence),
      'foundOnUrl': serializer.toJson<String?>(foundOnUrl),
      'foundAt': serializer.toJson<int?>(foundAt),
      'isPrimary': serializer.toJson<bool>(isPrimary),
      'position': serializer.toJson<int>(position),
    };
  }

  ContactRow copyWith({
    int? id,
    String? leadId,
    String? kind,
    String? value,
    String? typeLabel,
    Value<int?> phoneKind = const Value.absent(),
    bool? emailRoleBased,
    bool? emailDisposable,
    bool? emailDomainHasMx,
    bool? emailMatchesWebsiteDomain,
    int? status,
    double? confidence,
    Value<String?> foundOnUrl = const Value.absent(),
    Value<int?> foundAt = const Value.absent(),
    bool? isPrimary,
    int? position,
  }) => ContactRow(
    id: id ?? this.id,
    leadId: leadId ?? this.leadId,
    kind: kind ?? this.kind,
    value: value ?? this.value,
    typeLabel: typeLabel ?? this.typeLabel,
    phoneKind: phoneKind.present ? phoneKind.value : this.phoneKind,
    emailRoleBased: emailRoleBased ?? this.emailRoleBased,
    emailDisposable: emailDisposable ?? this.emailDisposable,
    emailDomainHasMx: emailDomainHasMx ?? this.emailDomainHasMx,
    emailMatchesWebsiteDomain:
        emailMatchesWebsiteDomain ?? this.emailMatchesWebsiteDomain,
    status: status ?? this.status,
    confidence: confidence ?? this.confidence,
    foundOnUrl: foundOnUrl.present ? foundOnUrl.value : this.foundOnUrl,
    foundAt: foundAt.present ? foundAt.value : this.foundAt,
    isPrimary: isPrimary ?? this.isPrimary,
    position: position ?? this.position,
  );
  ContactRow copyWithCompanion(ContactPointsCompanion data) {
    return ContactRow(
      id: data.id.present ? data.id.value : this.id,
      leadId: data.leadId.present ? data.leadId.value : this.leadId,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
      typeLabel: data.typeLabel.present ? data.typeLabel.value : this.typeLabel,
      phoneKind: data.phoneKind.present ? data.phoneKind.value : this.phoneKind,
      emailRoleBased: data.emailRoleBased.present
          ? data.emailRoleBased.value
          : this.emailRoleBased,
      emailDisposable: data.emailDisposable.present
          ? data.emailDisposable.value
          : this.emailDisposable,
      emailDomainHasMx: data.emailDomainHasMx.present
          ? data.emailDomainHasMx.value
          : this.emailDomainHasMx,
      emailMatchesWebsiteDomain: data.emailMatchesWebsiteDomain.present
          ? data.emailMatchesWebsiteDomain.value
          : this.emailMatchesWebsiteDomain,
      status: data.status.present ? data.status.value : this.status,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      foundOnUrl: data.foundOnUrl.present
          ? data.foundOnUrl.value
          : this.foundOnUrl,
      foundAt: data.foundAt.present ? data.foundAt.value : this.foundAt,
      isPrimary: data.isPrimary.present ? data.isPrimary.value : this.isPrimary,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContactRow(')
          ..write('id: $id, ')
          ..write('leadId: $leadId, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('typeLabel: $typeLabel, ')
          ..write('phoneKind: $phoneKind, ')
          ..write('emailRoleBased: $emailRoleBased, ')
          ..write('emailDisposable: $emailDisposable, ')
          ..write('emailDomainHasMx: $emailDomainHasMx, ')
          ..write('emailMatchesWebsiteDomain: $emailMatchesWebsiteDomain, ')
          ..write('status: $status, ')
          ..write('confidence: $confidence, ')
          ..write('foundOnUrl: $foundOnUrl, ')
          ..write('foundAt: $foundAt, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    leadId,
    kind,
    value,
    typeLabel,
    phoneKind,
    emailRoleBased,
    emailDisposable,
    emailDomainHasMx,
    emailMatchesWebsiteDomain,
    status,
    confidence,
    foundOnUrl,
    foundAt,
    isPrimary,
    position,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContactRow &&
          other.id == this.id &&
          other.leadId == this.leadId &&
          other.kind == this.kind &&
          other.value == this.value &&
          other.typeLabel == this.typeLabel &&
          other.phoneKind == this.phoneKind &&
          other.emailRoleBased == this.emailRoleBased &&
          other.emailDisposable == this.emailDisposable &&
          other.emailDomainHasMx == this.emailDomainHasMx &&
          other.emailMatchesWebsiteDomain == this.emailMatchesWebsiteDomain &&
          other.status == this.status &&
          other.confidence == this.confidence &&
          other.foundOnUrl == this.foundOnUrl &&
          other.foundAt == this.foundAt &&
          other.isPrimary == this.isPrimary &&
          other.position == this.position);
}

class ContactPointsCompanion extends UpdateCompanion<ContactRow> {
  final Value<int> id;
  final Value<String> leadId;
  final Value<String> kind;
  final Value<String> value;
  final Value<String> typeLabel;
  final Value<int?> phoneKind;
  final Value<bool> emailRoleBased;
  final Value<bool> emailDisposable;
  final Value<bool> emailDomainHasMx;
  final Value<bool> emailMatchesWebsiteDomain;
  final Value<int> status;
  final Value<double> confidence;
  final Value<String?> foundOnUrl;
  final Value<int?> foundAt;
  final Value<bool> isPrimary;
  final Value<int> position;
  const ContactPointsCompanion({
    this.id = const Value.absent(),
    this.leadId = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
    this.typeLabel = const Value.absent(),
    this.phoneKind = const Value.absent(),
    this.emailRoleBased = const Value.absent(),
    this.emailDisposable = const Value.absent(),
    this.emailDomainHasMx = const Value.absent(),
    this.emailMatchesWebsiteDomain = const Value.absent(),
    this.status = const Value.absent(),
    this.confidence = const Value.absent(),
    this.foundOnUrl = const Value.absent(),
    this.foundAt = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.position = const Value.absent(),
  });
  ContactPointsCompanion.insert({
    this.id = const Value.absent(),
    required String leadId,
    required String kind,
    required String value,
    this.typeLabel = const Value.absent(),
    this.phoneKind = const Value.absent(),
    this.emailRoleBased = const Value.absent(),
    this.emailDisposable = const Value.absent(),
    this.emailDomainHasMx = const Value.absent(),
    this.emailMatchesWebsiteDomain = const Value.absent(),
    this.status = const Value.absent(),
    this.confidence = const Value.absent(),
    this.foundOnUrl = const Value.absent(),
    this.foundAt = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.position = const Value.absent(),
  }) : leadId = Value(leadId),
       kind = Value(kind),
       value = Value(value);
  static Insertable<ContactRow> custom({
    Expression<int>? id,
    Expression<String>? leadId,
    Expression<String>? kind,
    Expression<String>? value,
    Expression<String>? typeLabel,
    Expression<int>? phoneKind,
    Expression<bool>? emailRoleBased,
    Expression<bool>? emailDisposable,
    Expression<bool>? emailDomainHasMx,
    Expression<bool>? emailMatchesWebsiteDomain,
    Expression<int>? status,
    Expression<double>? confidence,
    Expression<String>? foundOnUrl,
    Expression<int>? foundAt,
    Expression<bool>? isPrimary,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (leadId != null) 'lead_id': leadId,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
      if (typeLabel != null) 'type_label': typeLabel,
      if (phoneKind != null) 'phone_kind': phoneKind,
      if (emailRoleBased != null) 'email_role_based': emailRoleBased,
      if (emailDisposable != null) 'email_disposable': emailDisposable,
      if (emailDomainHasMx != null) 'email_domain_has_mx': emailDomainHasMx,
      if (emailMatchesWebsiteDomain != null)
        'email_matches_website_domain': emailMatchesWebsiteDomain,
      if (status != null) 'status': status,
      if (confidence != null) 'confidence': confidence,
      if (foundOnUrl != null) 'found_on_url': foundOnUrl,
      if (foundAt != null) 'found_at': foundAt,
      if (isPrimary != null) 'is_primary': isPrimary,
      if (position != null) 'position': position,
    });
  }

  ContactPointsCompanion copyWith({
    Value<int>? id,
    Value<String>? leadId,
    Value<String>? kind,
    Value<String>? value,
    Value<String>? typeLabel,
    Value<int?>? phoneKind,
    Value<bool>? emailRoleBased,
    Value<bool>? emailDisposable,
    Value<bool>? emailDomainHasMx,
    Value<bool>? emailMatchesWebsiteDomain,
    Value<int>? status,
    Value<double>? confidence,
    Value<String?>? foundOnUrl,
    Value<int?>? foundAt,
    Value<bool>? isPrimary,
    Value<int>? position,
  }) {
    return ContactPointsCompanion(
      id: id ?? this.id,
      leadId: leadId ?? this.leadId,
      kind: kind ?? this.kind,
      value: value ?? this.value,
      typeLabel: typeLabel ?? this.typeLabel,
      phoneKind: phoneKind ?? this.phoneKind,
      emailRoleBased: emailRoleBased ?? this.emailRoleBased,
      emailDisposable: emailDisposable ?? this.emailDisposable,
      emailDomainHasMx: emailDomainHasMx ?? this.emailDomainHasMx,
      emailMatchesWebsiteDomain:
          emailMatchesWebsiteDomain ?? this.emailMatchesWebsiteDomain,
      status: status ?? this.status,
      confidence: confidence ?? this.confidence,
      foundOnUrl: foundOnUrl ?? this.foundOnUrl,
      foundAt: foundAt ?? this.foundAt,
      isPrimary: isPrimary ?? this.isPrimary,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (leadId.present) {
      map['lead_id'] = Variable<String>(leadId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (typeLabel.present) {
      map['type_label'] = Variable<String>(typeLabel.value);
    }
    if (phoneKind.present) {
      map['phone_kind'] = Variable<int>(phoneKind.value);
    }
    if (emailRoleBased.present) {
      map['email_role_based'] = Variable<bool>(emailRoleBased.value);
    }
    if (emailDisposable.present) {
      map['email_disposable'] = Variable<bool>(emailDisposable.value);
    }
    if (emailDomainHasMx.present) {
      map['email_domain_has_mx'] = Variable<bool>(emailDomainHasMx.value);
    }
    if (emailMatchesWebsiteDomain.present) {
      map['email_matches_website_domain'] = Variable<bool>(
        emailMatchesWebsiteDomain.value,
      );
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (foundOnUrl.present) {
      map['found_on_url'] = Variable<String>(foundOnUrl.value);
    }
    if (foundAt.present) {
      map['found_at'] = Variable<int>(foundAt.value);
    }
    if (isPrimary.present) {
      map['is_primary'] = Variable<bool>(isPrimary.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContactPointsCompanion(')
          ..write('id: $id, ')
          ..write('leadId: $leadId, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('typeLabel: $typeLabel, ')
          ..write('phoneKind: $phoneKind, ')
          ..write('emailRoleBased: $emailRoleBased, ')
          ..write('emailDisposable: $emailDisposable, ')
          ..write('emailDomainHasMx: $emailDomainHasMx, ')
          ..write('emailMatchesWebsiteDomain: $emailMatchesWebsiteDomain, ')
          ..write('status: $status, ')
          ..write('confidence: $confidence, ')
          ..write('foundOnUrl: $foundOnUrl, ')
          ..write('foundAt: $foundAt, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $LeadSourcesTable extends LeadSources
    with TableInfo<$LeadSourcesTable, LeadSourceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LeadSourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _leadIdMeta = const VerificationMeta('leadId');
  @override
  late final GeneratedColumn<String> leadId = GeneratedColumn<String>(
    'lead_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES leads (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<int> source = GeneratedColumn<int>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [leadId, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lead_sources';
  @override
  VerificationContext validateIntegrity(
    Insertable<LeadSourceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lead_id')) {
      context.handle(
        _leadIdMeta,
        leadId.isAcceptableOrUnknown(data['lead_id']!, _leadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_leadIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {leadId, source};
  @override
  LeadSourceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LeadSourceRow(
      leadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lead_id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source'],
      )!,
    );
  }

  @override
  $LeadSourcesTable createAlias(String alias) {
    return $LeadSourcesTable(attachedDatabase, alias);
  }
}

class LeadSourceRow extends DataClass implements Insertable<LeadSourceRow> {
  final String leadId;
  final int source;
  const LeadSourceRow({required this.leadId, required this.source});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lead_id'] = Variable<String>(leadId);
    map['source'] = Variable<int>(source);
    return map;
  }

  LeadSourcesCompanion toCompanion(bool nullToAbsent) {
    return LeadSourcesCompanion(leadId: Value(leadId), source: Value(source));
  }

  factory LeadSourceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LeadSourceRow(
      leadId: serializer.fromJson<String>(json['leadId']),
      source: serializer.fromJson<int>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'leadId': serializer.toJson<String>(leadId),
      'source': serializer.toJson<int>(source),
    };
  }

  LeadSourceRow copyWith({String? leadId, int? source}) => LeadSourceRow(
    leadId: leadId ?? this.leadId,
    source: source ?? this.source,
  );
  LeadSourceRow copyWithCompanion(LeadSourcesCompanion data) {
    return LeadSourceRow(
      leadId: data.leadId.present ? data.leadId.value : this.leadId,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LeadSourceRow(')
          ..write('leadId: $leadId, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(leadId, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LeadSourceRow &&
          other.leadId == this.leadId &&
          other.source == this.source);
}

class LeadSourcesCompanion extends UpdateCompanion<LeadSourceRow> {
  final Value<String> leadId;
  final Value<int> source;
  final Value<int> rowid;
  const LeadSourcesCompanion({
    this.leadId = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LeadSourcesCompanion.insert({
    required String leadId,
    required int source,
    this.rowid = const Value.absent(),
  }) : leadId = Value(leadId),
       source = Value(source);
  static Insertable<LeadSourceRow> custom({
    Expression<String>? leadId,
    Expression<int>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (leadId != null) 'lead_id': leadId,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LeadSourcesCompanion copyWith({
    Value<String>? leadId,
    Value<int>? source,
    Value<int>? rowid,
  }) {
    return LeadSourcesCompanion(
      leadId: leadId ?? this.leadId,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (leadId.present) {
      map['lead_id'] = Variable<String>(leadId.value);
    }
    if (source.present) {
      map['source'] = Variable<int>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LeadSourcesCompanion(')
          ..write('leadId: $leadId, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SocialLinksTable extends SocialLinks
    with TableInfo<$SocialLinksTable, SocialLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SocialLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _leadIdMeta = const VerificationMeta('leadId');
  @override
  late final GeneratedColumn<String> leadId = GeneratedColumn<String>(
    'lead_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES leads (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<int> source = GeneratedColumn<int>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [leadId, source, url];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'social_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<SocialLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lead_id')) {
      context.handle(
        _leadIdMeta,
        leadId.isAcceptableOrUnknown(data['lead_id']!, _leadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_leadIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {leadId, source};
  @override
  SocialLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SocialLinkRow(
      leadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lead_id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
    );
  }

  @override
  $SocialLinksTable createAlias(String alias) {
    return $SocialLinksTable(attachedDatabase, alias);
  }
}

class SocialLinkRow extends DataClass implements Insertable<SocialLinkRow> {
  final String leadId;
  final int source;
  final String url;
  const SocialLinkRow({
    required this.leadId,
    required this.source,
    required this.url,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lead_id'] = Variable<String>(leadId);
    map['source'] = Variable<int>(source);
    map['url'] = Variable<String>(url);
    return map;
  }

  SocialLinksCompanion toCompanion(bool nullToAbsent) {
    return SocialLinksCompanion(
      leadId: Value(leadId),
      source: Value(source),
      url: Value(url),
    );
  }

  factory SocialLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SocialLinkRow(
      leadId: serializer.fromJson<String>(json['leadId']),
      source: serializer.fromJson<int>(json['source']),
      url: serializer.fromJson<String>(json['url']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'leadId': serializer.toJson<String>(leadId),
      'source': serializer.toJson<int>(source),
      'url': serializer.toJson<String>(url),
    };
  }

  SocialLinkRow copyWith({String? leadId, int? source, String? url}) =>
      SocialLinkRow(
        leadId: leadId ?? this.leadId,
        source: source ?? this.source,
        url: url ?? this.url,
      );
  SocialLinkRow copyWithCompanion(SocialLinksCompanion data) {
    return SocialLinkRow(
      leadId: data.leadId.present ? data.leadId.value : this.leadId,
      source: data.source.present ? data.source.value : this.source,
      url: data.url.present ? data.url.value : this.url,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SocialLinkRow(')
          ..write('leadId: $leadId, ')
          ..write('source: $source, ')
          ..write('url: $url')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(leadId, source, url);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SocialLinkRow &&
          other.leadId == this.leadId &&
          other.source == this.source &&
          other.url == this.url);
}

class SocialLinksCompanion extends UpdateCompanion<SocialLinkRow> {
  final Value<String> leadId;
  final Value<int> source;
  final Value<String> url;
  final Value<int> rowid;
  const SocialLinksCompanion({
    this.leadId = const Value.absent(),
    this.source = const Value.absent(),
    this.url = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SocialLinksCompanion.insert({
    required String leadId,
    required int source,
    required String url,
    this.rowid = const Value.absent(),
  }) : leadId = Value(leadId),
       source = Value(source),
       url = Value(url);
  static Insertable<SocialLinkRow> custom({
    Expression<String>? leadId,
    Expression<int>? source,
    Expression<String>? url,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (leadId != null) 'lead_id': leadId,
      if (source != null) 'source': source,
      if (url != null) 'url': url,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SocialLinksCompanion copyWith({
    Value<String>? leadId,
    Value<int>? source,
    Value<String>? url,
    Value<int>? rowid,
  }) {
    return SocialLinksCompanion(
      leadId: leadId ?? this.leadId,
      source: source ?? this.source,
      url: url ?? this.url,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (leadId.present) {
      map['lead_id'] = Variable<String>(leadId.value);
    }
    if (source.present) {
      map['source'] = Variable<int>(source.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SocialLinksCompanion(')
          ..write('leadId: $leadId, ')
          ..write('source: $source, ')
          ..write('url: $url, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, TagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _leadIdMeta = const VerificationMeta('leadId');
  @override
  late final GeneratedColumn<String> leadId = GeneratedColumn<String>(
    'lead_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES leads (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagKeyMeta = const VerificationMeta('tagKey');
  @override
  late final GeneratedColumn<String> tagKey = GeneratedColumn<String>(
    'tag_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [leadId, tag, tagKey, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lead_id')) {
      context.handle(
        _leadIdMeta,
        leadId.isAcceptableOrUnknown(data['lead_id']!, _leadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_leadIdMeta);
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    } else if (isInserting) {
      context.missing(_tagMeta);
    }
    if (data.containsKey('tag_key')) {
      context.handle(
        _tagKeyMeta,
        tagKey.isAcceptableOrUnknown(data['tag_key']!, _tagKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_tagKeyMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {leadId, tagKey};
  @override
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      leadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lead_id'],
      )!,
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
      tagKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_key'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class TagRow extends DataClass implements Insertable<TagRow> {
  final String leadId;
  final String tag;
  final String tagKey;
  final int position;
  const TagRow({
    required this.leadId,
    required this.tag,
    required this.tagKey,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lead_id'] = Variable<String>(leadId);
    map['tag'] = Variable<String>(tag);
    map['tag_key'] = Variable<String>(tagKey);
    map['position'] = Variable<int>(position);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      leadId: Value(leadId),
      tag: Value(tag),
      tagKey: Value(tagKey),
      position: Value(position),
    );
  }

  factory TagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      leadId: serializer.fromJson<String>(json['leadId']),
      tag: serializer.fromJson<String>(json['tag']),
      tagKey: serializer.fromJson<String>(json['tagKey']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'leadId': serializer.toJson<String>(leadId),
      'tag': serializer.toJson<String>(tag),
      'tagKey': serializer.toJson<String>(tagKey),
      'position': serializer.toJson<int>(position),
    };
  }

  TagRow copyWith({
    String? leadId,
    String? tag,
    String? tagKey,
    int? position,
  }) => TagRow(
    leadId: leadId ?? this.leadId,
    tag: tag ?? this.tag,
    tagKey: tagKey ?? this.tagKey,
    position: position ?? this.position,
  );
  TagRow copyWithCompanion(TagsCompanion data) {
    return TagRow(
      leadId: data.leadId.present ? data.leadId.value : this.leadId,
      tag: data.tag.present ? data.tag.value : this.tag,
      tagKey: data.tagKey.present ? data.tagKey.value : this.tagKey,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('leadId: $leadId, ')
          ..write('tag: $tag, ')
          ..write('tagKey: $tagKey, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(leadId, tag, tagKey, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.leadId == this.leadId &&
          other.tag == this.tag &&
          other.tagKey == this.tagKey &&
          other.position == this.position);
}

class TagsCompanion extends UpdateCompanion<TagRow> {
  final Value<String> leadId;
  final Value<String> tag;
  final Value<String> tagKey;
  final Value<int> position;
  final Value<int> rowid;
  const TagsCompanion({
    this.leadId = const Value.absent(),
    this.tag = const Value.absent(),
    this.tagKey = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String leadId,
    required String tag,
    required String tagKey,
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : leadId = Value(leadId),
       tag = Value(tag),
       tagKey = Value(tagKey);
  static Insertable<TagRow> custom({
    Expression<String>? leadId,
    Expression<String>? tag,
    Expression<String>? tagKey,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (leadId != null) 'lead_id': leadId,
      if (tag != null) 'tag': tag,
      if (tagKey != null) 'tag_key': tagKey,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? leadId,
    Value<String>? tag,
    Value<String>? tagKey,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      leadId: leadId ?? this.leadId,
      tag: tag ?? this.tag,
      tagKey: tagKey ?? this.tagKey,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (leadId.present) {
      map['lead_id'] = Variable<String>(leadId.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (tagKey.present) {
      map['tag_key'] = Variable<String>(tagKey.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('leadId: $leadId, ')
          ..write('tag: $tag, ')
          ..write('tagKey: $tagKey, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ListsTable extends Lists with TableInfo<$ListsTable, ListRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ListsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameKeyMeta = const VerificationMeta(
    'nameKey',
  );
  @override
  late final GeneratedColumn<String> nameKey = GeneratedColumn<String>(
    'name_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, nameKey, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lists';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_key')) {
      context.handle(
        _nameKeyMeta,
        nameKey.isAcceptableOrUnknown(data['name_key']!, _nameKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_nameKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ListRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ListsTable createAlias(String alias) {
    return $ListsTable(attachedDatabase, alias);
  }
}

class ListRow extends DataClass implements Insertable<ListRow> {
  final String id;
  final String name;
  final String nameKey;
  final int createdAt;
  const ListRow({
    required this.id,
    required this.name,
    required this.nameKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['name_key'] = Variable<String>(nameKey);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  ListsCompanion toCompanion(bool nullToAbsent) {
    return ListsCompanion(
      id: Value(id),
      name: Value(name),
      nameKey: Value(nameKey),
      createdAt: Value(createdAt),
    );
  }

  factory ListRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nameKey: serializer.fromJson<String>(json['nameKey']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'nameKey': serializer.toJson<String>(nameKey),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  ListRow copyWith({
    String? id,
    String? name,
    String? nameKey,
    int? createdAt,
  }) => ListRow(
    id: id ?? this.id,
    name: name ?? this.name,
    nameKey: nameKey ?? this.nameKey,
    createdAt: createdAt ?? this.createdAt,
  );
  ListRow copyWithCompanion(ListsCompanion data) {
    return ListRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nameKey: data.nameKey.present ? data.nameKey.value : this.nameKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, nameKey, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.nameKey == this.nameKey &&
          other.createdAt == this.createdAt);
}

class ListsCompanion extends UpdateCompanion<ListRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> nameKey;
  final Value<int> createdAt;
  final Value<int> rowid;
  const ListsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nameKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ListsCompanion.insert({
    required String id,
    required String name,
    required String nameKey,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       nameKey = Value(nameKey),
       createdAt = Value(createdAt);
  static Insertable<ListRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? nameKey,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nameKey != null) 'name_key': nameKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ListsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? nameKey,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return ListsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameKey.present) {
      map['name_key'] = Variable<String>(nameKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ListMembersTable extends ListMembers
    with TableInfo<$ListMembersTable, ListMemberRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ListMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lists (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _leadIdMeta = const VerificationMeta('leadId');
  @override
  late final GeneratedColumn<String> leadId = GeneratedColumn<String>(
    'lead_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES leads (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [listId, leadId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'list_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListMemberRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('lead_id')) {
      context.handle(
        _leadIdMeta,
        leadId.isAcceptableOrUnknown(data['lead_id']!, _leadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_leadIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {listId, leadId};
  @override
  ListMemberRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListMemberRow(
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      )!,
      leadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lead_id'],
      )!,
    );
  }

  @override
  $ListMembersTable createAlias(String alias) {
    return $ListMembersTable(attachedDatabase, alias);
  }
}

class ListMemberRow extends DataClass implements Insertable<ListMemberRow> {
  final String listId;
  final String leadId;
  const ListMemberRow({required this.listId, required this.leadId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['list_id'] = Variable<String>(listId);
    map['lead_id'] = Variable<String>(leadId);
    return map;
  }

  ListMembersCompanion toCompanion(bool nullToAbsent) {
    return ListMembersCompanion(listId: Value(listId), leadId: Value(leadId));
  }

  factory ListMemberRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListMemberRow(
      listId: serializer.fromJson<String>(json['listId']),
      leadId: serializer.fromJson<String>(json['leadId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'listId': serializer.toJson<String>(listId),
      'leadId': serializer.toJson<String>(leadId),
    };
  }

  ListMemberRow copyWith({String? listId, String? leadId}) => ListMemberRow(
    listId: listId ?? this.listId,
    leadId: leadId ?? this.leadId,
  );
  ListMemberRow copyWithCompanion(ListMembersCompanion data) {
    return ListMemberRow(
      listId: data.listId.present ? data.listId.value : this.listId,
      leadId: data.leadId.present ? data.leadId.value : this.leadId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListMemberRow(')
          ..write('listId: $listId, ')
          ..write('leadId: $leadId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(listId, leadId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListMemberRow &&
          other.listId == this.listId &&
          other.leadId == this.leadId);
}

class ListMembersCompanion extends UpdateCompanion<ListMemberRow> {
  final Value<String> listId;
  final Value<String> leadId;
  final Value<int> rowid;
  const ListMembersCompanion({
    this.listId = const Value.absent(),
    this.leadId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ListMembersCompanion.insert({
    required String listId,
    required String leadId,
    this.rowid = const Value.absent(),
  }) : listId = Value(listId),
       leadId = Value(leadId);
  static Insertable<ListMemberRow> custom({
    Expression<String>? listId,
    Expression<String>? leadId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (listId != null) 'list_id': listId,
      if (leadId != null) 'lead_id': leadId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ListMembersCompanion copyWith({
    Value<String>? listId,
    Value<String>? leadId,
    Value<int>? rowid,
  }) {
    return ListMembersCompanion(
      listId: listId ?? this.listId,
      leadId: leadId ?? this.leadId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (leadId.present) {
      map['lead_id'] = Variable<String>(leadId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListMembersCompanion(')
          ..write('listId: $listId, ')
          ..write('leadId: $leadId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SearchHistoryTable extends SearchHistory
    with TableInfo<$SearchHistoryTable, SearchHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SearchHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nichesMeta = const VerificationMeta('niches');
  @override
  late final GeneratedColumn<String> niches = GeneratedColumn<String>(
    'niches',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationsMeta = const VerificationMeta(
    'locations',
  );
  @override
  late final GeneratedColumn<String> locations = GeneratedColumn<String>(
    'locations',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcesMeta = const VerificationMeta(
    'sources',
  );
  @override
  late final GeneratedColumn<String> sources = GeneratedColumn<String>(
    'sources',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('maps'),
  );
  static const VerificationMeta _radiusKmMeta = const VerificationMeta(
    'radiusKm',
  );
  @override
  late final GeneratedColumn<double> radiusKm = GeneratedColumn<double>(
    'radius_km',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(25),
  );
  static const VerificationMeta _countryMeta = const VerificationMeta(
    'country',
  );
  @override
  late final GeneratedColumn<String> country = GeneratedColumn<String>(
    'country',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('India'),
  );
  static const VerificationMeta _leadCountMeta = const VerificationMeta(
    'leadCount',
  );
  @override
  late final GeneratedColumn<int> leadCount = GeneratedColumn<int>(
    'lead_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    niches,
    locations,
    sources,
    radiusKm,
    country,
    leadCount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'search_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<SearchHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('niches')) {
      context.handle(
        _nichesMeta,
        niches.isAcceptableOrUnknown(data['niches']!, _nichesMeta),
      );
    } else if (isInserting) {
      context.missing(_nichesMeta);
    }
    if (data.containsKey('locations')) {
      context.handle(
        _locationsMeta,
        locations.isAcceptableOrUnknown(data['locations']!, _locationsMeta),
      );
    } else if (isInserting) {
      context.missing(_locationsMeta);
    }
    if (data.containsKey('sources')) {
      context.handle(
        _sourcesMeta,
        sources.isAcceptableOrUnknown(data['sources']!, _sourcesMeta),
      );
    }
    if (data.containsKey('radius_km')) {
      context.handle(
        _radiusKmMeta,
        radiusKm.isAcceptableOrUnknown(data['radius_km']!, _radiusKmMeta),
      );
    }
    if (data.containsKey('country')) {
      context.handle(
        _countryMeta,
        country.isAcceptableOrUnknown(data['country']!, _countryMeta),
      );
    }
    if (data.containsKey('lead_count')) {
      context.handle(
        _leadCountMeta,
        leadCount.isAcceptableOrUnknown(data['lead_count']!, _leadCountMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SearchHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SearchHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      niches: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}niches'],
      )!,
      locations: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locations'],
      )!,
      sources: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sources'],
      )!,
      radiusKm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}radius_km'],
      )!,
      country: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country'],
      )!,
      leadCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lead_count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SearchHistoryTable createAlias(String alias) {
    return $SearchHistoryTable(attachedDatabase, alias);
  }
}

class SearchHistoryRow extends DataClass
    implements Insertable<SearchHistoryRow> {
  final String id;
  final String niches;
  final String locations;
  final String sources;
  final double radiusKm;
  final String country;
  final int leadCount;
  final int createdAt;
  const SearchHistoryRow({
    required this.id,
    required this.niches,
    required this.locations,
    required this.sources,
    required this.radiusKm,
    required this.country,
    required this.leadCount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['niches'] = Variable<String>(niches);
    map['locations'] = Variable<String>(locations);
    map['sources'] = Variable<String>(sources);
    map['radius_km'] = Variable<double>(radiusKm);
    map['country'] = Variable<String>(country);
    map['lead_count'] = Variable<int>(leadCount);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  SearchHistoryCompanion toCompanion(bool nullToAbsent) {
    return SearchHistoryCompanion(
      id: Value(id),
      niches: Value(niches),
      locations: Value(locations),
      sources: Value(sources),
      radiusKm: Value(radiusKm),
      country: Value(country),
      leadCount: Value(leadCount),
      createdAt: Value(createdAt),
    );
  }

  factory SearchHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SearchHistoryRow(
      id: serializer.fromJson<String>(json['id']),
      niches: serializer.fromJson<String>(json['niches']),
      locations: serializer.fromJson<String>(json['locations']),
      sources: serializer.fromJson<String>(json['sources']),
      radiusKm: serializer.fromJson<double>(json['radiusKm']),
      country: serializer.fromJson<String>(json['country']),
      leadCount: serializer.fromJson<int>(json['leadCount']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'niches': serializer.toJson<String>(niches),
      'locations': serializer.toJson<String>(locations),
      'sources': serializer.toJson<String>(sources),
      'radiusKm': serializer.toJson<double>(radiusKm),
      'country': serializer.toJson<String>(country),
      'leadCount': serializer.toJson<int>(leadCount),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  SearchHistoryRow copyWith({
    String? id,
    String? niches,
    String? locations,
    String? sources,
    double? radiusKm,
    String? country,
    int? leadCount,
    int? createdAt,
  }) => SearchHistoryRow(
    id: id ?? this.id,
    niches: niches ?? this.niches,
    locations: locations ?? this.locations,
    sources: sources ?? this.sources,
    radiusKm: radiusKm ?? this.radiusKm,
    country: country ?? this.country,
    leadCount: leadCount ?? this.leadCount,
    createdAt: createdAt ?? this.createdAt,
  );
  SearchHistoryRow copyWithCompanion(SearchHistoryCompanion data) {
    return SearchHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      niches: data.niches.present ? data.niches.value : this.niches,
      locations: data.locations.present ? data.locations.value : this.locations,
      sources: data.sources.present ? data.sources.value : this.sources,
      radiusKm: data.radiusKm.present ? data.radiusKm.value : this.radiusKm,
      country: data.country.present ? data.country.value : this.country,
      leadCount: data.leadCount.present ? data.leadCount.value : this.leadCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SearchHistoryRow(')
          ..write('id: $id, ')
          ..write('niches: $niches, ')
          ..write('locations: $locations, ')
          ..write('sources: $sources, ')
          ..write('radiusKm: $radiusKm, ')
          ..write('country: $country, ')
          ..write('leadCount: $leadCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    niches,
    locations,
    sources,
    radiusKm,
    country,
    leadCount,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SearchHistoryRow &&
          other.id == this.id &&
          other.niches == this.niches &&
          other.locations == this.locations &&
          other.sources == this.sources &&
          other.radiusKm == this.radiusKm &&
          other.country == this.country &&
          other.leadCount == this.leadCount &&
          other.createdAt == this.createdAt);
}

class SearchHistoryCompanion extends UpdateCompanion<SearchHistoryRow> {
  final Value<String> id;
  final Value<String> niches;
  final Value<String> locations;
  final Value<String> sources;
  final Value<double> radiusKm;
  final Value<String> country;
  final Value<int> leadCount;
  final Value<int> createdAt;
  final Value<int> rowid;
  const SearchHistoryCompanion({
    this.id = const Value.absent(),
    this.niches = const Value.absent(),
    this.locations = const Value.absent(),
    this.sources = const Value.absent(),
    this.radiusKm = const Value.absent(),
    this.country = const Value.absent(),
    this.leadCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SearchHistoryCompanion.insert({
    required String id,
    required String niches,
    required String locations,
    this.sources = const Value.absent(),
    this.radiusKm = const Value.absent(),
    this.country = const Value.absent(),
    this.leadCount = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       niches = Value(niches),
       locations = Value(locations),
       createdAt = Value(createdAt);
  static Insertable<SearchHistoryRow> custom({
    Expression<String>? id,
    Expression<String>? niches,
    Expression<String>? locations,
    Expression<String>? sources,
    Expression<double>? radiusKm,
    Expression<String>? country,
    Expression<int>? leadCount,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (niches != null) 'niches': niches,
      if (locations != null) 'locations': locations,
      if (sources != null) 'sources': sources,
      if (radiusKm != null) 'radius_km': radiusKm,
      if (country != null) 'country': country,
      if (leadCount != null) 'lead_count': leadCount,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SearchHistoryCompanion copyWith({
    Value<String>? id,
    Value<String>? niches,
    Value<String>? locations,
    Value<String>? sources,
    Value<double>? radiusKm,
    Value<String>? country,
    Value<int>? leadCount,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return SearchHistoryCompanion(
      id: id ?? this.id,
      niches: niches ?? this.niches,
      locations: locations ?? this.locations,
      sources: sources ?? this.sources,
      radiusKm: radiusKm ?? this.radiusKm,
      country: country ?? this.country,
      leadCount: leadCount ?? this.leadCount,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (niches.present) {
      map['niches'] = Variable<String>(niches.value);
    }
    if (locations.present) {
      map['locations'] = Variable<String>(locations.value);
    }
    if (sources.present) {
      map['sources'] = Variable<String>(sources.value);
    }
    if (radiusKm.present) {
      map['radius_km'] = Variable<double>(radiusKm.value);
    }
    if (country.present) {
      map['country'] = Variable<String>(country.value);
    }
    if (leadCount.present) {
      map['lead_count'] = Variable<int>(leadCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SearchHistoryCompanion(')
          ..write('id: $id, ')
          ..write('niches: $niches, ')
          ..write('locations: $locations, ')
          ..write('sources: $sources, ')
          ..write('radiusKm: $radiusKm, ')
          ..write('country: $country, ')
          ..write('leadCount: $leadCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LeadsTable leads = $LeadsTable(this);
  late final $ContactPointsTable contactPoints = $ContactPointsTable(this);
  late final $LeadSourcesTable leadSources = $LeadSourcesTable(this);
  late final $SocialLinksTable socialLinks = $SocialLinksTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $ListsTable lists = $ListsTable(this);
  late final $ListMembersTable listMembers = $ListMembersTable(this);
  late final $SearchHistoryTable searchHistory = $SearchHistoryTable(this);
  late final Index leadsStatusIdx = Index(
    'leads_status_idx',
    'CREATE INDEX leads_status_idx ON leads (status)',
  );
  late final Index leadsReminderIdx = Index(
    'leads_reminder_idx',
    'CREATE INDEX leads_reminder_idx ON leads (reminder_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    leads,
    contactPoints,
    leadSources,
    socialLinks,
    tags,
    lists,
    listMembers,
    searchHistory,
    leadsStatusIdx,
    leadsReminderIdx,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'leads',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('contact_points', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'leads',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('lead_sources', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'leads',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('social_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'leads',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('tags', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'lists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('list_members', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'leads',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('list_members', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$LeadsTableCreateCompanionBuilder =
    LeadsCompanion Function({
      required String id,
      required String name,
      Value<String> category,
      Value<String> address,
      Value<String> area,
      Value<String> city,
      Value<String> state,
      Value<String> country,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> website,
      Value<double?> rating,
      Value<int?> reviewCount,
      Value<bool?> isOpenNow,
      Value<String?> openingHours,
      Value<int> confidenceScore,
      required int discoveredAt,
      Value<bool> isSaved,
      Value<int?> savedAt,
      Value<int> status,
      Value<String> note,
      Value<int?> reminderAt,
      Value<String> signature,
      Value<String> searchText,
      Value<String> searchDigits,
      Value<String> nameFold,
      Value<int> rowid,
    });
typedef $$LeadsTableUpdateCompanionBuilder =
    LeadsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> category,
      Value<String> address,
      Value<String> area,
      Value<String> city,
      Value<String> state,
      Value<String> country,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> website,
      Value<double?> rating,
      Value<int?> reviewCount,
      Value<bool?> isOpenNow,
      Value<String?> openingHours,
      Value<int> confidenceScore,
      Value<int> discoveredAt,
      Value<bool> isSaved,
      Value<int?> savedAt,
      Value<int> status,
      Value<String> note,
      Value<int?> reminderAt,
      Value<String> signature,
      Value<String> searchText,
      Value<String> searchDigits,
      Value<String> nameFold,
      Value<int> rowid,
    });

final class $$LeadsTableReferences
    extends BaseReferences<_$AppDatabase, $LeadsTable, LeadRow> {
  $$LeadsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ContactPointsTable, List<ContactRow>>
  _contactPointsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.contactPoints,
    aliasName: 'leads__id__contact_points__lead_id',
  );

  $$ContactPointsTableProcessedTableManager get contactPointsRefs {
    final manager = $$ContactPointsTableTableManager(
      $_db,
      $_db.contactPoints,
    ).filter((f) => f.leadId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_contactPointsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LeadSourcesTable, List<LeadSourceRow>>
  _leadSourcesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.leadSources,
    aliasName: 'leads__id__lead_sources__lead_id',
  );

  $$LeadSourcesTableProcessedTableManager get leadSourcesRefs {
    final manager = $$LeadSourcesTableTableManager(
      $_db,
      $_db.leadSources,
    ).filter((f) => f.leadId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_leadSourcesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SocialLinksTable, List<SocialLinkRow>>
  _socialLinksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.socialLinks,
    aliasName: 'leads__id__social_links__lead_id',
  );

  $$SocialLinksTableProcessedTableManager get socialLinksRefs {
    final manager = $$SocialLinksTableTableManager(
      $_db,
      $_db.socialLinks,
    ).filter((f) => f.leadId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_socialLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TagsTable, List<TagRow>> _tagsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tags,
    aliasName: 'leads__id__tags__lead_id',
  );

  $$TagsTableProcessedTableManager get tagsRefs {
    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.leadId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ListMembersTable, List<ListMemberRow>>
  _listMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.listMembers,
    aliasName: 'leads__id__list_members__lead_id',
  );

  $$ListMembersTableProcessedTableManager get listMembersRefs {
    final manager = $$ListMembersTableTableManager(
      $_db,
      $_db.listMembers,
    ).filter((f) => f.leadId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_listMembersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LeadsTableFilterComposer extends Composer<_$AppDatabase, $LeadsTable> {
  $$LeadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get area => $composableBuilder(
    column: $table.area,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get country => $composableBuilder(
    column: $table.country,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get website => $composableBuilder(
    column: $table.website,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reviewCount => $composableBuilder(
    column: $table.reviewCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOpenNow => $composableBuilder(
    column: $table.isOpenNow,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openingHours => $composableBuilder(
    column: $table.openingHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confidenceScore => $composableBuilder(
    column: $table.confidenceScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSaved => $composableBuilder(
    column: $table.isSaved,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderAt => $composableBuilder(
    column: $table.reminderAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchDigits => $composableBuilder(
    column: $table.searchDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameFold => $composableBuilder(
    column: $table.nameFold,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> contactPointsRefs(
    Expression<bool> Function($$ContactPointsTableFilterComposer f) f,
  ) {
    final $$ContactPointsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.contactPoints,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ContactPointsTableFilterComposer(
            $db: $db,
            $table: $db.contactPoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> leadSourcesRefs(
    Expression<bool> Function($$LeadSourcesTableFilterComposer f) f,
  ) {
    final $$LeadSourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.leadSources,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadSourcesTableFilterComposer(
            $db: $db,
            $table: $db.leadSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> socialLinksRefs(
    Expression<bool> Function($$SocialLinksTableFilterComposer f) f,
  ) {
    final $$SocialLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.socialLinks,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SocialLinksTableFilterComposer(
            $db: $db,
            $table: $db.socialLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tagsRefs(
    Expression<bool> Function($$TagsTableFilterComposer f) f,
  ) {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> listMembersRefs(
    Expression<bool> Function($$ListMembersTableFilterComposer f) f,
  ) {
    final $$ListMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listMembers,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListMembersTableFilterComposer(
            $db: $db,
            $table: $db.listMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LeadsTableOrderingComposer
    extends Composer<_$AppDatabase, $LeadsTable> {
  $$LeadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get area => $composableBuilder(
    column: $table.area,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get country => $composableBuilder(
    column: $table.country,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get website => $composableBuilder(
    column: $table.website,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reviewCount => $composableBuilder(
    column: $table.reviewCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOpenNow => $composableBuilder(
    column: $table.isOpenNow,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openingHours => $composableBuilder(
    column: $table.openingHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confidenceScore => $composableBuilder(
    column: $table.confidenceScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSaved => $composableBuilder(
    column: $table.isSaved,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderAt => $composableBuilder(
    column: $table.reminderAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchDigits => $composableBuilder(
    column: $table.searchDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameFold => $composableBuilder(
    column: $table.nameFold,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LeadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LeadsTable> {
  $$LeadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get area =>
      $composableBuilder(column: $table.area, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get country =>
      $composableBuilder(column: $table.country, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get website =>
      $composableBuilder(column: $table.website, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<int> get reviewCount => $composableBuilder(
    column: $table.reviewCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isOpenNow =>
      $composableBuilder(column: $table.isOpenNow, builder: (column) => column);

  GeneratedColumn<String> get openingHours => $composableBuilder(
    column: $table.openingHours,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confidenceScore => $composableBuilder(
    column: $table.confidenceScore,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSaved =>
      $composableBuilder(column: $table.isSaved, builder: (column) => column);

  GeneratedColumn<int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get reminderAt => $composableBuilder(
    column: $table.reminderAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get signature =>
      $composableBuilder(column: $table.signature, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchDigits => $composableBuilder(
    column: $table.searchDigits,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nameFold =>
      $composableBuilder(column: $table.nameFold, builder: (column) => column);

  Expression<T> contactPointsRefs<T extends Object>(
    Expression<T> Function($$ContactPointsTableAnnotationComposer a) f,
  ) {
    final $$ContactPointsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.contactPoints,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ContactPointsTableAnnotationComposer(
            $db: $db,
            $table: $db.contactPoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> leadSourcesRefs<T extends Object>(
    Expression<T> Function($$LeadSourcesTableAnnotationComposer a) f,
  ) {
    final $$LeadSourcesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.leadSources,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadSourcesTableAnnotationComposer(
            $db: $db,
            $table: $db.leadSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> socialLinksRefs<T extends Object>(
    Expression<T> Function($$SocialLinksTableAnnotationComposer a) f,
  ) {
    final $$SocialLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.socialLinks,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SocialLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.socialLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tagsRefs<T extends Object>(
    Expression<T> Function($$TagsTableAnnotationComposer a) f,
  ) {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> listMembersRefs<T extends Object>(
    Expression<T> Function($$ListMembersTableAnnotationComposer a) f,
  ) {
    final $$ListMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listMembers,
      getReferencedColumn: (t) => t.leadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.listMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LeadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LeadsTable,
          LeadRow,
          $$LeadsTableFilterComposer,
          $$LeadsTableOrderingComposer,
          $$LeadsTableAnnotationComposer,
          $$LeadsTableCreateCompanionBuilder,
          $$LeadsTableUpdateCompanionBuilder,
          (LeadRow, $$LeadsTableReferences),
          LeadRow,
          PrefetchHooks Function({
            bool contactPointsRefs,
            bool leadSourcesRefs,
            bool socialLinksRefs,
            bool tagsRefs,
            bool listMembersRefs,
          })
        > {
  $$LeadsTableTableManager(_$AppDatabase db, $LeadsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LeadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LeadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LeadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> area = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> country = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> website = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<int?> reviewCount = const Value.absent(),
                Value<bool?> isOpenNow = const Value.absent(),
                Value<String?> openingHours = const Value.absent(),
                Value<int> confidenceScore = const Value.absent(),
                Value<int> discoveredAt = const Value.absent(),
                Value<bool> isSaved = const Value.absent(),
                Value<int?> savedAt = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int?> reminderAt = const Value.absent(),
                Value<String> signature = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> searchDigits = const Value.absent(),
                Value<String> nameFold = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeadsCompanion(
                id: id,
                name: name,
                category: category,
                address: address,
                area: area,
                city: city,
                state: state,
                country: country,
                latitude: latitude,
                longitude: longitude,
                website: website,
                rating: rating,
                reviewCount: reviewCount,
                isOpenNow: isOpenNow,
                openingHours: openingHours,
                confidenceScore: confidenceScore,
                discoveredAt: discoveredAt,
                isSaved: isSaved,
                savedAt: savedAt,
                status: status,
                note: note,
                reminderAt: reminderAt,
                signature: signature,
                searchText: searchText,
                searchDigits: searchDigits,
                nameFold: nameFold,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> category = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> area = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> country = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> website = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<int?> reviewCount = const Value.absent(),
                Value<bool?> isOpenNow = const Value.absent(),
                Value<String?> openingHours = const Value.absent(),
                Value<int> confidenceScore = const Value.absent(),
                required int discoveredAt,
                Value<bool> isSaved = const Value.absent(),
                Value<int?> savedAt = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int?> reminderAt = const Value.absent(),
                Value<String> signature = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> searchDigits = const Value.absent(),
                Value<String> nameFold = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeadsCompanion.insert(
                id: id,
                name: name,
                category: category,
                address: address,
                area: area,
                city: city,
                state: state,
                country: country,
                latitude: latitude,
                longitude: longitude,
                website: website,
                rating: rating,
                reviewCount: reviewCount,
                isOpenNow: isOpenNow,
                openingHours: openingHours,
                confidenceScore: confidenceScore,
                discoveredAt: discoveredAt,
                isSaved: isSaved,
                savedAt: savedAt,
                status: status,
                note: note,
                reminderAt: reminderAt,
                signature: signature,
                searchText: searchText,
                searchDigits: searchDigits,
                nameFold: nameFold,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LeadsTable, LeadRow>(table),
                  $$LeadsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                contactPointsRefs = false,
                leadSourcesRefs = false,
                socialLinksRefs = false,
                tagsRefs = false,
                listMembersRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (contactPointsRefs) db.contactPoints,
                    if (leadSourcesRefs) db.leadSources,
                    if (socialLinksRefs) db.socialLinks,
                    if (tagsRefs) db.tags,
                    if (listMembersRefs) db.listMembers,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (contactPointsRefs)
                        await $_getPrefetchedDataByColumns<
                          LeadRow,
                          $LeadsTable,
                          ContactRow,
                          $ContactPointsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LeadsTableReferences
                              ._contactPointsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LeadsTableReferences(
                                db,
                                table,
                                p0,
                              ).contactPointsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lead_id',
                          typedResults: items,
                        ),
                      if (leadSourcesRefs)
                        await $_getPrefetchedDataByColumns<
                          LeadRow,
                          $LeadsTable,
                          LeadSourceRow,
                          $LeadSourcesTable
                        >(
                          currentTable: table,
                          referencedTable: $$LeadsTableReferences
                              ._leadSourcesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LeadsTableReferences(
                                db,
                                table,
                                p0,
                              ).leadSourcesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lead_id',
                          typedResults: items,
                        ),
                      if (socialLinksRefs)
                        await $_getPrefetchedDataByColumns<
                          LeadRow,
                          $LeadsTable,
                          SocialLinkRow,
                          $SocialLinksTable
                        >(
                          currentTable: table,
                          referencedTable: $$LeadsTableReferences
                              ._socialLinksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LeadsTableReferences(
                                db,
                                table,
                                p0,
                              ).socialLinksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lead_id',
                          typedResults: items,
                        ),
                      if (tagsRefs)
                        await $_getPrefetchedDataByColumns<
                          LeadRow,
                          $LeadsTable,
                          TagRow,
                          $TagsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LeadsTableReferences
                              ._tagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LeadsTableReferences(db, table, p0).tagsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lead_id',
                          typedResults: items,
                        ),
                      if (listMembersRefs)
                        await $_getPrefetchedDataByColumns<
                          LeadRow,
                          $LeadsTable,
                          ListMemberRow,
                          $ListMembersTable
                        >(
                          currentTable: table,
                          referencedTable: $$LeadsTableReferences
                              ._listMembersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LeadsTableReferences(
                                db,
                                table,
                                p0,
                              ).listMembersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lead_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LeadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LeadsTable,
      LeadRow,
      $$LeadsTableFilterComposer,
      $$LeadsTableOrderingComposer,
      $$LeadsTableAnnotationComposer,
      $$LeadsTableCreateCompanionBuilder,
      $$LeadsTableUpdateCompanionBuilder,
      (LeadRow, $$LeadsTableReferences),
      LeadRow,
      PrefetchHooks Function({
        bool contactPointsRefs,
        bool leadSourcesRefs,
        bool socialLinksRefs,
        bool tagsRefs,
        bool listMembersRefs,
      })
    >;
typedef $$ContactPointsTableCreateCompanionBuilder =
    ContactPointsCompanion Function({
      Value<int> id,
      required String leadId,
      required String kind,
      required String value,
      Value<String> typeLabel,
      Value<int?> phoneKind,
      Value<bool> emailRoleBased,
      Value<bool> emailDisposable,
      Value<bool> emailDomainHasMx,
      Value<bool> emailMatchesWebsiteDomain,
      Value<int> status,
      Value<double> confidence,
      Value<String?> foundOnUrl,
      Value<int?> foundAt,
      Value<bool> isPrimary,
      Value<int> position,
    });
typedef $$ContactPointsTableUpdateCompanionBuilder =
    ContactPointsCompanion Function({
      Value<int> id,
      Value<String> leadId,
      Value<String> kind,
      Value<String> value,
      Value<String> typeLabel,
      Value<int?> phoneKind,
      Value<bool> emailRoleBased,
      Value<bool> emailDisposable,
      Value<bool> emailDomainHasMx,
      Value<bool> emailMatchesWebsiteDomain,
      Value<int> status,
      Value<double> confidence,
      Value<String?> foundOnUrl,
      Value<int?> foundAt,
      Value<bool> isPrimary,
      Value<int> position,
    });

final class $$ContactPointsTableReferences
    extends BaseReferences<_$AppDatabase, $ContactPointsTable, ContactRow> {
  $$ContactPointsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $LeadsTable _leadIdTable(_$AppDatabase db) =>
      db.leads.createAlias('contact_points__lead_id__leads__id');

  $$LeadsTableProcessedTableManager get leadId {
    final $_column = $_itemColumn<String>('lead_id')!;

    final manager = $$LeadsTableTableManager(
      $_db,
      $_db.leads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_leadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ContactPointsTableFilterComposer
    extends Composer<_$AppDatabase, $ContactPointsTable> {
  $$ContactPointsTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get typeLabel => $composableBuilder(
    column: $table.typeLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get phoneKind => $composableBuilder(
    column: $table.phoneKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get emailRoleBased => $composableBuilder(
    column: $table.emailRoleBased,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get emailDisposable => $composableBuilder(
    column: $table.emailDisposable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get emailDomainHasMx => $composableBuilder(
    column: $table.emailDomainHasMx,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get emailMatchesWebsiteDomain => $composableBuilder(
    column: $table.emailMatchesWebsiteDomain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get foundOnUrl => $composableBuilder(
    column: $table.foundOnUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get foundAt => $composableBuilder(
    column: $table.foundAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $$LeadsTableFilterComposer get leadId {
    final $$LeadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableFilterComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ContactPointsTableOrderingComposer
    extends Composer<_$AppDatabase, $ContactPointsTable> {
  $$ContactPointsTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get typeLabel => $composableBuilder(
    column: $table.typeLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get phoneKind => $composableBuilder(
    column: $table.phoneKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get emailRoleBased => $composableBuilder(
    column: $table.emailRoleBased,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get emailDisposable => $composableBuilder(
    column: $table.emailDisposable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get emailDomainHasMx => $composableBuilder(
    column: $table.emailDomainHasMx,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get emailMatchesWebsiteDomain => $composableBuilder(
    column: $table.emailMatchesWebsiteDomain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get foundOnUrl => $composableBuilder(
    column: $table.foundOnUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get foundAt => $composableBuilder(
    column: $table.foundAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $$LeadsTableOrderingComposer get leadId {
    final $$LeadsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableOrderingComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ContactPointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ContactPointsTable> {
  $$ContactPointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get typeLabel =>
      $composableBuilder(column: $table.typeLabel, builder: (column) => column);

  GeneratedColumn<int> get phoneKind =>
      $composableBuilder(column: $table.phoneKind, builder: (column) => column);

  GeneratedColumn<bool> get emailRoleBased => $composableBuilder(
    column: $table.emailRoleBased,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get emailDisposable => $composableBuilder(
    column: $table.emailDisposable,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get emailDomainHasMx => $composableBuilder(
    column: $table.emailDomainHasMx,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get emailMatchesWebsiteDomain => $composableBuilder(
    column: $table.emailMatchesWebsiteDomain,
    builder: (column) => column,
  );

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get foundOnUrl => $composableBuilder(
    column: $table.foundOnUrl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get foundAt =>
      $composableBuilder(column: $table.foundAt, builder: (column) => column);

  GeneratedColumn<bool> get isPrimary =>
      $composableBuilder(column: $table.isPrimary, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$LeadsTableAnnotationComposer get leadId {
    final $$LeadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableAnnotationComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ContactPointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ContactPointsTable,
          ContactRow,
          $$ContactPointsTableFilterComposer,
          $$ContactPointsTableOrderingComposer,
          $$ContactPointsTableAnnotationComposer,
          $$ContactPointsTableCreateCompanionBuilder,
          $$ContactPointsTableUpdateCompanionBuilder,
          (ContactRow, $$ContactPointsTableReferences),
          ContactRow,
          PrefetchHooks Function({bool leadId})
        > {
  $$ContactPointsTableTableManager(_$AppDatabase db, $ContactPointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContactPointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContactPointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContactPointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> leadId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<String> typeLabel = const Value.absent(),
                Value<int?> phoneKind = const Value.absent(),
                Value<bool> emailRoleBased = const Value.absent(),
                Value<bool> emailDisposable = const Value.absent(),
                Value<bool> emailDomainHasMx = const Value.absent(),
                Value<bool> emailMatchesWebsiteDomain = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String?> foundOnUrl = const Value.absent(),
                Value<int?> foundAt = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => ContactPointsCompanion(
                id: id,
                leadId: leadId,
                kind: kind,
                value: value,
                typeLabel: typeLabel,
                phoneKind: phoneKind,
                emailRoleBased: emailRoleBased,
                emailDisposable: emailDisposable,
                emailDomainHasMx: emailDomainHasMx,
                emailMatchesWebsiteDomain: emailMatchesWebsiteDomain,
                status: status,
                confidence: confidence,
                foundOnUrl: foundOnUrl,
                foundAt: foundAt,
                isPrimary: isPrimary,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String leadId,
                required String kind,
                required String value,
                Value<String> typeLabel = const Value.absent(),
                Value<int?> phoneKind = const Value.absent(),
                Value<bool> emailRoleBased = const Value.absent(),
                Value<bool> emailDisposable = const Value.absent(),
                Value<bool> emailDomainHasMx = const Value.absent(),
                Value<bool> emailMatchesWebsiteDomain = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String?> foundOnUrl = const Value.absent(),
                Value<int?> foundAt = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => ContactPointsCompanion.insert(
                id: id,
                leadId: leadId,
                kind: kind,
                value: value,
                typeLabel: typeLabel,
                phoneKind: phoneKind,
                emailRoleBased: emailRoleBased,
                emailDisposable: emailDisposable,
                emailDomainHasMx: emailDomainHasMx,
                emailMatchesWebsiteDomain: emailMatchesWebsiteDomain,
                status: status,
                confidence: confidence,
                foundOnUrl: foundOnUrl,
                foundAt: foundAt,
                isPrimary: isPrimary,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ContactPointsTable, ContactRow>(table),
                  $$ContactPointsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({leadId = false}) {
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
                    if (leadId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.leadId,
                                referencedTable: $$ContactPointsTableReferences
                                    ._leadIdTable(db),
                                referencedColumn: $$ContactPointsTableReferences
                                    ._leadIdTable(db)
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

typedef $$ContactPointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ContactPointsTable,
      ContactRow,
      $$ContactPointsTableFilterComposer,
      $$ContactPointsTableOrderingComposer,
      $$ContactPointsTableAnnotationComposer,
      $$ContactPointsTableCreateCompanionBuilder,
      $$ContactPointsTableUpdateCompanionBuilder,
      (ContactRow, $$ContactPointsTableReferences),
      ContactRow,
      PrefetchHooks Function({bool leadId})
    >;
typedef $$LeadSourcesTableCreateCompanionBuilder =
    LeadSourcesCompanion Function({
      required String leadId,
      required int source,
      Value<int> rowid,
    });
typedef $$LeadSourcesTableUpdateCompanionBuilder =
    LeadSourcesCompanion Function({
      Value<String> leadId,
      Value<int> source,
      Value<int> rowid,
    });

final class $$LeadSourcesTableReferences
    extends BaseReferences<_$AppDatabase, $LeadSourcesTable, LeadSourceRow> {
  $$LeadSourcesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LeadsTable _leadIdTable(_$AppDatabase db) =>
      db.leads.createAlias('lead_sources__lead_id__leads__id');

  $$LeadsTableProcessedTableManager get leadId {
    final $_column = $_itemColumn<String>('lead_id')!;

    final manager = $$LeadsTableTableManager(
      $_db,
      $_db.leads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_leadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LeadSourcesTableFilterComposer
    extends Composer<_$AppDatabase, $LeadSourcesTable> {
  $$LeadSourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  $$LeadsTableFilterComposer get leadId {
    final $$LeadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableFilterComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LeadSourcesTableOrderingComposer
    extends Composer<_$AppDatabase, $LeadSourcesTable> {
  $$LeadSourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  $$LeadsTableOrderingComposer get leadId {
    final $$LeadsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableOrderingComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LeadSourcesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LeadSourcesTable> {
  $$LeadSourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  $$LeadsTableAnnotationComposer get leadId {
    final $$LeadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableAnnotationComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LeadSourcesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LeadSourcesTable,
          LeadSourceRow,
          $$LeadSourcesTableFilterComposer,
          $$LeadSourcesTableOrderingComposer,
          $$LeadSourcesTableAnnotationComposer,
          $$LeadSourcesTableCreateCompanionBuilder,
          $$LeadSourcesTableUpdateCompanionBuilder,
          (LeadSourceRow, $$LeadSourcesTableReferences),
          LeadSourceRow,
          PrefetchHooks Function({bool leadId})
        > {
  $$LeadSourcesTableTableManager(_$AppDatabase db, $LeadSourcesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LeadSourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LeadSourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LeadSourcesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> leadId = const Value.absent(),
                Value<int> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeadSourcesCompanion(
                leadId: leadId,
                source: source,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String leadId,
                required int source,
                Value<int> rowid = const Value.absent(),
              }) => LeadSourcesCompanion.insert(
                leadId: leadId,
                source: source,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LeadSourcesTable, LeadSourceRow>(table),
                  $$LeadSourcesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({leadId = false}) {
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
                    if (leadId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.leadId,
                                referencedTable: $$LeadSourcesTableReferences
                                    ._leadIdTable(db),
                                referencedColumn: $$LeadSourcesTableReferences
                                    ._leadIdTable(db)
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

typedef $$LeadSourcesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LeadSourcesTable,
      LeadSourceRow,
      $$LeadSourcesTableFilterComposer,
      $$LeadSourcesTableOrderingComposer,
      $$LeadSourcesTableAnnotationComposer,
      $$LeadSourcesTableCreateCompanionBuilder,
      $$LeadSourcesTableUpdateCompanionBuilder,
      (LeadSourceRow, $$LeadSourcesTableReferences),
      LeadSourceRow,
      PrefetchHooks Function({bool leadId})
    >;
typedef $$SocialLinksTableCreateCompanionBuilder =
    SocialLinksCompanion Function({
      required String leadId,
      required int source,
      required String url,
      Value<int> rowid,
    });
typedef $$SocialLinksTableUpdateCompanionBuilder =
    SocialLinksCompanion Function({
      Value<String> leadId,
      Value<int> source,
      Value<String> url,
      Value<int> rowid,
    });

final class $$SocialLinksTableReferences
    extends BaseReferences<_$AppDatabase, $SocialLinksTable, SocialLinkRow> {
  $$SocialLinksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LeadsTable _leadIdTable(_$AppDatabase db) =>
      db.leads.createAlias('social_links__lead_id__leads__id');

  $$LeadsTableProcessedTableManager get leadId {
    final $_column = $_itemColumn<String>('lead_id')!;

    final manager = $$LeadsTableTableManager(
      $_db,
      $_db.leads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_leadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SocialLinksTableFilterComposer
    extends Composer<_$AppDatabase, $SocialLinksTable> {
  $$SocialLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  $$LeadsTableFilterComposer get leadId {
    final $$LeadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableFilterComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SocialLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $SocialLinksTable> {
  $$SocialLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  $$LeadsTableOrderingComposer get leadId {
    final $$LeadsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableOrderingComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SocialLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $SocialLinksTable> {
  $$SocialLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  $$LeadsTableAnnotationComposer get leadId {
    final $$LeadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableAnnotationComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SocialLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SocialLinksTable,
          SocialLinkRow,
          $$SocialLinksTableFilterComposer,
          $$SocialLinksTableOrderingComposer,
          $$SocialLinksTableAnnotationComposer,
          $$SocialLinksTableCreateCompanionBuilder,
          $$SocialLinksTableUpdateCompanionBuilder,
          (SocialLinkRow, $$SocialLinksTableReferences),
          SocialLinkRow,
          PrefetchHooks Function({bool leadId})
        > {
  $$SocialLinksTableTableManager(_$AppDatabase db, $SocialLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SocialLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SocialLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SocialLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> leadId = const Value.absent(),
                Value<int> source = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SocialLinksCompanion(
                leadId: leadId,
                source: source,
                url: url,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String leadId,
                required int source,
                required String url,
                Value<int> rowid = const Value.absent(),
              }) => SocialLinksCompanion.insert(
                leadId: leadId,
                source: source,
                url: url,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SocialLinksTable, SocialLinkRow>(table),
                  $$SocialLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({leadId = false}) {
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
                    if (leadId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.leadId,
                                referencedTable: $$SocialLinksTableReferences
                                    ._leadIdTable(db),
                                referencedColumn: $$SocialLinksTableReferences
                                    ._leadIdTable(db)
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

typedef $$SocialLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SocialLinksTable,
      SocialLinkRow,
      $$SocialLinksTableFilterComposer,
      $$SocialLinksTableOrderingComposer,
      $$SocialLinksTableAnnotationComposer,
      $$SocialLinksTableCreateCompanionBuilder,
      $$SocialLinksTableUpdateCompanionBuilder,
      (SocialLinkRow, $$SocialLinksTableReferences),
      SocialLinkRow,
      PrefetchHooks Function({bool leadId})
    >;
typedef $$TagsTableCreateCompanionBuilder =
    TagsCompanion Function({
      required String leadId,
      required String tag,
      required String tagKey,
      Value<int> position,
      Value<int> rowid,
    });
typedef $$TagsTableUpdateCompanionBuilder =
    TagsCompanion Function({
      Value<String> leadId,
      Value<String> tag,
      Value<String> tagKey,
      Value<int> position,
      Value<int> rowid,
    });

final class $$TagsTableReferences
    extends BaseReferences<_$AppDatabase, $TagsTable, TagRow> {
  $$TagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LeadsTable _leadIdTable(_$AppDatabase db) =>
      db.leads.createAlias('tags__lead_id__leads__id');

  $$LeadsTableProcessedTableManager get leadId {
    final $_column = $_itemColumn<String>('lead_id')!;

    final manager = $$LeadsTableTableManager(
      $_db,
      $_db.leads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_leadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TagsTableFilterComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagKey => $composableBuilder(
    column: $table.tagKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $$LeadsTableFilterComposer get leadId {
    final $$LeadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableFilterComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableOrderingComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagKey => $composableBuilder(
    column: $table.tagKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $$LeadsTableOrderingComposer get leadId {
    final $$LeadsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableOrderingComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  GeneratedColumn<String> get tagKey =>
      $composableBuilder(column: $table.tagKey, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$LeadsTableAnnotationComposer get leadId {
    final $$LeadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableAnnotationComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTable,
          TagRow,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (TagRow, $$TagsTableReferences),
          TagRow,
          PrefetchHooks Function({bool leadId})
        > {
  $$TagsTableTableManager(_$AppDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> leadId = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<String> tagKey = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion(
                leadId: leadId,
                tag: tag,
                tagKey: tagKey,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String leadId,
                required String tag,
                required String tagKey,
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion.insert(
                leadId: leadId,
                tag: tag,
                tagKey: tagKey,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TagsTable, TagRow>(table),
                  $$TagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({leadId = false}) {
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
                    if (leadId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.leadId,
                                referencedTable: $$TagsTableReferences
                                    ._leadIdTable(db),
                                referencedColumn: $$TagsTableReferences
                                    ._leadIdTable(db)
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

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTable,
      TagRow,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (TagRow, $$TagsTableReferences),
      TagRow,
      PrefetchHooks Function({bool leadId})
    >;
typedef $$ListsTableCreateCompanionBuilder =
    ListsCompanion Function({
      required String id,
      required String name,
      required String nameKey,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$ListsTableUpdateCompanionBuilder =
    ListsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> nameKey,
      Value<int> createdAt,
      Value<int> rowid,
    });

final class $$ListsTableReferences
    extends BaseReferences<_$AppDatabase, $ListsTable, ListRow> {
  $$ListsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ListMembersTable, List<ListMemberRow>>
  _listMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.listMembers,
    aliasName: 'lists__id__list_members__list_id',
  );

  $$ListMembersTableProcessedTableManager get listMembersRefs {
    final manager = $$ListMembersTableTableManager(
      $_db,
      $_db.listMembers,
    ).filter((f) => f.listId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_listMembersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ListsTableFilterComposer extends Composer<_$AppDatabase, $ListsTable> {
  $$ListsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> listMembersRefs(
    Expression<bool> Function($$ListMembersTableFilterComposer f) f,
  ) {
    final $$ListMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listMembers,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListMembersTableFilterComposer(
            $db: $db,
            $table: $db.listMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ListsTableOrderingComposer
    extends Composer<_$AppDatabase, $ListsTable> {
  $$ListsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ListsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ListsTable> {
  $$ListsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nameKey =>
      $composableBuilder(column: $table.nameKey, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> listMembersRefs<T extends Object>(
    Expression<T> Function($$ListMembersTableAnnotationComposer a) f,
  ) {
    final $$ListMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listMembers,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.listMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ListsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ListsTable,
          ListRow,
          $$ListsTableFilterComposer,
          $$ListsTableOrderingComposer,
          $$ListsTableAnnotationComposer,
          $$ListsTableCreateCompanionBuilder,
          $$ListsTableUpdateCompanionBuilder,
          (ListRow, $$ListsTableReferences),
          ListRow,
          PrefetchHooks Function({bool listMembersRefs})
        > {
  $$ListsTableTableManager(_$AppDatabase db, $ListsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ListsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ListsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ListsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> nameKey = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListsCompanion(
                id: id,
                name: name,
                nameKey: nameKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String nameKey,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ListsCompanion.insert(
                id: id,
                name: name,
                nameKey: nameKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ListsTable, ListRow>(table),
                  $$ListsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({listMembersRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (listMembersRefs) db.listMembers],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (listMembersRefs)
                    await $_getPrefetchedDataByColumns<
                      ListRow,
                      $ListsTable,
                      ListMemberRow,
                      $ListMembersTable
                    >(
                      currentTable: table,
                      referencedTable: $$ListsTableReferences
                          ._listMembersRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ListsTableReferences(db, table, p0).listMembersRefs,
                      currentColumn: 'id',
                      referencedColumn: 'list_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ListsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ListsTable,
      ListRow,
      $$ListsTableFilterComposer,
      $$ListsTableOrderingComposer,
      $$ListsTableAnnotationComposer,
      $$ListsTableCreateCompanionBuilder,
      $$ListsTableUpdateCompanionBuilder,
      (ListRow, $$ListsTableReferences),
      ListRow,
      PrefetchHooks Function({bool listMembersRefs})
    >;
typedef $$ListMembersTableCreateCompanionBuilder =
    ListMembersCompanion Function({
      required String listId,
      required String leadId,
      Value<int> rowid,
    });
typedef $$ListMembersTableUpdateCompanionBuilder =
    ListMembersCompanion Function({
      Value<String> listId,
      Value<String> leadId,
      Value<int> rowid,
    });

final class $$ListMembersTableReferences
    extends BaseReferences<_$AppDatabase, $ListMembersTable, ListMemberRow> {
  $$ListMembersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ListsTable _listIdTable(_$AppDatabase db) =>
      db.lists.createAlias('list_members__list_id__lists__id');

  $$ListsTableProcessedTableManager get listId {
    final $_column = $_itemColumn<String>('list_id')!;

    final manager = $$ListsTableTableManager(
      $_db,
      $_db.lists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_listIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LeadsTable _leadIdTable(_$AppDatabase db) =>
      db.leads.createAlias('list_members__lead_id__leads__id');

  $$LeadsTableProcessedTableManager get leadId {
    final $_column = $_itemColumn<String>('lead_id')!;

    final manager = $$LeadsTableTableManager(
      $_db,
      $_db.leads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_leadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ListMembersTableFilterComposer
    extends Composer<_$AppDatabase, $ListMembersTable> {
  $$ListMembersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ListsTableFilterComposer get listId {
    final $$ListsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.lists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListsTableFilterComposer(
            $db: $db,
            $table: $db.lists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LeadsTableFilterComposer get leadId {
    final $$LeadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableFilterComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListMembersTableOrderingComposer
    extends Composer<_$AppDatabase, $ListMembersTable> {
  $$ListMembersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ListsTableOrderingComposer get listId {
    final $$ListsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.lists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListsTableOrderingComposer(
            $db: $db,
            $table: $db.lists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LeadsTableOrderingComposer get leadId {
    final $$LeadsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableOrderingComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListMembersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ListMembersTable> {
  $$ListMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ListsTableAnnotationComposer get listId {
    final $$ListsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.lists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListsTableAnnotationComposer(
            $db: $db,
            $table: $db.lists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LeadsTableAnnotationComposer get leadId {
    final $$LeadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leadId,
      referencedTable: $db.leads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeadsTableAnnotationComposer(
            $db: $db,
            $table: $db.leads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListMembersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ListMembersTable,
          ListMemberRow,
          $$ListMembersTableFilterComposer,
          $$ListMembersTableOrderingComposer,
          $$ListMembersTableAnnotationComposer,
          $$ListMembersTableCreateCompanionBuilder,
          $$ListMembersTableUpdateCompanionBuilder,
          (ListMemberRow, $$ListMembersTableReferences),
          ListMemberRow,
          PrefetchHooks Function({bool listId, bool leadId})
        > {
  $$ListMembersTableTableManager(_$AppDatabase db, $ListMembersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ListMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ListMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ListMembersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> listId = const Value.absent(),
                Value<String> leadId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListMembersCompanion(
                listId: listId,
                leadId: leadId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String listId,
                required String leadId,
                Value<int> rowid = const Value.absent(),
              }) => ListMembersCompanion.insert(
                listId: listId,
                leadId: leadId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ListMembersTable, ListMemberRow>(table),
                  $$ListMembersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({listId = false, leadId = false}) {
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
                    if (listId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.listId,
                                referencedTable: $$ListMembersTableReferences
                                    ._listIdTable(db),
                                referencedColumn: $$ListMembersTableReferences
                                    ._listIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (leadId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.leadId,
                                referencedTable: $$ListMembersTableReferences
                                    ._leadIdTable(db),
                                referencedColumn: $$ListMembersTableReferences
                                    ._leadIdTable(db)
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

typedef $$ListMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ListMembersTable,
      ListMemberRow,
      $$ListMembersTableFilterComposer,
      $$ListMembersTableOrderingComposer,
      $$ListMembersTableAnnotationComposer,
      $$ListMembersTableCreateCompanionBuilder,
      $$ListMembersTableUpdateCompanionBuilder,
      (ListMemberRow, $$ListMembersTableReferences),
      ListMemberRow,
      PrefetchHooks Function({bool listId, bool leadId})
    >;
typedef $$SearchHistoryTableCreateCompanionBuilder =
    SearchHistoryCompanion Function({
      required String id,
      required String niches,
      required String locations,
      Value<String> sources,
      Value<double> radiusKm,
      Value<String> country,
      Value<int> leadCount,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$SearchHistoryTableUpdateCompanionBuilder =
    SearchHistoryCompanion Function({
      Value<String> id,
      Value<String> niches,
      Value<String> locations,
      Value<String> sources,
      Value<double> radiusKm,
      Value<String> country,
      Value<int> leadCount,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$SearchHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $SearchHistoryTable> {
  $$SearchHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get niches => $composableBuilder(
    column: $table.niches,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locations => $composableBuilder(
    column: $table.locations,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sources => $composableBuilder(
    column: $table.sources,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get radiusKm => $composableBuilder(
    column: $table.radiusKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get country => $composableBuilder(
    column: $table.country,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leadCount => $composableBuilder(
    column: $table.leadCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SearchHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $SearchHistoryTable> {
  $$SearchHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get niches => $composableBuilder(
    column: $table.niches,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locations => $composableBuilder(
    column: $table.locations,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sources => $composableBuilder(
    column: $table.sources,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get radiusKm => $composableBuilder(
    column: $table.radiusKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get country => $composableBuilder(
    column: $table.country,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leadCount => $composableBuilder(
    column: $table.leadCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SearchHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $SearchHistoryTable> {
  $$SearchHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get niches =>
      $composableBuilder(column: $table.niches, builder: (column) => column);

  GeneratedColumn<String> get locations =>
      $composableBuilder(column: $table.locations, builder: (column) => column);

  GeneratedColumn<String> get sources =>
      $composableBuilder(column: $table.sources, builder: (column) => column);

  GeneratedColumn<double> get radiusKm =>
      $composableBuilder(column: $table.radiusKm, builder: (column) => column);

  GeneratedColumn<String> get country =>
      $composableBuilder(column: $table.country, builder: (column) => column);

  GeneratedColumn<int> get leadCount =>
      $composableBuilder(column: $table.leadCount, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SearchHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SearchHistoryTable,
          SearchHistoryRow,
          $$SearchHistoryTableFilterComposer,
          $$SearchHistoryTableOrderingComposer,
          $$SearchHistoryTableAnnotationComposer,
          $$SearchHistoryTableCreateCompanionBuilder,
          $$SearchHistoryTableUpdateCompanionBuilder,
          (
            SearchHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $SearchHistoryTable,
              SearchHistoryRow
            >,
          ),
          SearchHistoryRow,
          PrefetchHooks Function()
        > {
  $$SearchHistoryTableTableManager(_$AppDatabase db, $SearchHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SearchHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SearchHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SearchHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> niches = const Value.absent(),
                Value<String> locations = const Value.absent(),
                Value<String> sources = const Value.absent(),
                Value<double> radiusKm = const Value.absent(),
                Value<String> country = const Value.absent(),
                Value<int> leadCount = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SearchHistoryCompanion(
                id: id,
                niches: niches,
                locations: locations,
                sources: sources,
                radiusKm: radiusKm,
                country: country,
                leadCount: leadCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String niches,
                required String locations,
                Value<String> sources = const Value.absent(),
                Value<double> radiusKm = const Value.absent(),
                Value<String> country = const Value.absent(),
                Value<int> leadCount = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => SearchHistoryCompanion.insert(
                id: id,
                niches: niches,
                locations: locations,
                sources: sources,
                radiusKm: radiusKm,
                country: country,
                leadCount: leadCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SearchHistoryTable, SearchHistoryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SearchHistoryTable,
                    SearchHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SearchHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SearchHistoryTable,
      SearchHistoryRow,
      $$SearchHistoryTableFilterComposer,
      $$SearchHistoryTableOrderingComposer,
      $$SearchHistoryTableAnnotationComposer,
      $$SearchHistoryTableCreateCompanionBuilder,
      $$SearchHistoryTableUpdateCompanionBuilder,
      (
        SearchHistoryRow,
        BaseReferences<_$AppDatabase, $SearchHistoryTable, SearchHistoryRow>,
      ),
      SearchHistoryRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LeadsTableTableManager get leads =>
      $$LeadsTableTableManager(_db, _db.leads);
  $$ContactPointsTableTableManager get contactPoints =>
      $$ContactPointsTableTableManager(_db, _db.contactPoints);
  $$LeadSourcesTableTableManager get leadSources =>
      $$LeadSourcesTableTableManager(_db, _db.leadSources);
  $$SocialLinksTableTableManager get socialLinks =>
      $$SocialLinksTableTableManager(_db, _db.socialLinks);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$ListsTableTableManager get lists =>
      $$ListsTableTableManager(_db, _db.lists);
  $$ListMembersTableTableManager get listMembers =>
      $$ListMembersTableTableManager(_db, _db.listMembers);
  $$SearchHistoryTableTableManager get searchHistory =>
      $$SearchHistoryTableTableManager(_db, _db.searchHistory);
}
