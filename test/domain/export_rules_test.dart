import 'package:clienthunt/domain/export/cell_safety.dart';
import 'package:clienthunt/domain/export/contact_lists.dart';
import 'package:clienthunt/domain/export/export_file_name.dart';
import 'package:clienthunt/domain/export/export_plan.dart';
import 'package:clienthunt/domain/export/export_planner.dart';
import 'package:clienthunt/domain/export/export_size_estimator.dart';
import 'package:clienthunt/domain/export/export_table.dart';
import 'package:clienthunt/domain/export/lead_signature.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The pure export rules: signature, scope, cleanup, columns, escaping, the
/// file name and the estimate. No widget, no file system.
void main() {
  const ExportOptions defaults = ExportOptions();

  Lead lead({
    required String id,
    String name = 'Acme Dental',
    String? phone = '+91 79 4000 1234',
    String? email = 'hello@acme.example',
    String? website = 'https://www.acme.example/about',
    List<PhoneContact>? phones,
    List<EmailContact>? emails,
    Set<LeadSource> sources = const <LeadSource>{LeadSource.maps},
    Map<LeadSource, String> socialLinks = const <LeadSource, String>{},
    String address = '12 MG Road',
    String area = 'Navrangpura',
    String city = 'Ahmedabad',
    String state = 'Gujarat',
    String category = 'Dental clinic',
    double? rating = 4.5,
    int? reviews = 120,
    String note = '',
    List<String> tags = const <String>[],
    LeadStatus status = LeadStatus.newLead,
    DateTime? discoveredAt,
  }) {
    return Lead(
      id: id,
      name: name,
      category: category,
      address: address,
      area: area,
      city: city,
      state: state,
      phones:
          phones ??
          <PhoneContact>[if (phone != null) PhoneContact(value: phone)],
      emails:
          emails ??
          <EmailContact>[if (email != null) EmailContact(value: email)],
      website: website,
      sources: sources,
      socialLinks: socialLinks,
      rating: rating,
      reviewCount: reviews,
      note: note,
      tags: tags,
      status: status,
      discoveredAt: discoveredAt ?? DateTime(2026, 11, 26),
    );
  }

  group('LeadSignature', () {
    test('uses the last ten digits of the primary phone', () {
      expect(LeadSignature.of(lead(id: 'a')), 'phone:7940001234');
      expect(
        LeadSignature.of(lead(id: 'b', phone: '07940001234')),
        'phone:7940001234',
      );
    });

    test('falls back to the lowercased email', () {
      final Lead a = lead(id: 'a', phone: null, email: 'Hello@Acme.Example');
      final Lead b = lead(id: 'b', phone: null);
      expect(LeadSignature.of(a), 'email:hello@acme.example');
      expect(LeadSignature.of(a), LeadSignature.of(b));
    });

    test('falls back to the website domain plus the name', () {
      final Lead a = lead(
        id: 'a',
        phone: null,
        email: null,
        website: 'https://www.Acme.Example/contact',
      );
      final Lead b = lead(
        id: 'b',
        phone: null,
        email: null,
        website: 'acme.example',
        name: 'ACME DENTAL ',
      );
      expect(LeadSignature.of(a), 'name:acme.example|acme dental');
      expect(LeadSignature.of(a), LeadSignature.of(b));
    });
  });

  group('ExportPlanner scope', () {
    final List<Lead> pool = <Lead>[
      lead(id: 'all'),
      lead(id: 'email', phone: null),
      lead(id: 'phone', email: null, phone: '+91 79 4000 9999'),
      lead(id: 'none', phone: null, email: null),
    ];

    test('all leads keeps display order', () {
      final ExportPlan plan = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>[],
        options: defaults,
      );
      expect(plan.leads.map((Lead l) => l.id), <String>[
        'all',
        'email',
        'phone',
        'none',
      ]);
    });

    test('selected only is the subset in pool order', () {
      final ExportPlan plan = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>['none', 'email', 'missing'],
        options: defaults.copyWith(scope: ExportScope.selectedOnly),
      );
      expect(plan.leads.map((Lead l) => l.id), <String>['email', 'none']);
    });

    test('email and phone scopes filter on the lead', () {
      final ExportPlan email = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>[],
        options: defaults.copyWith(scope: ExportScope.onlyWithEmail),
      );
      final ExportPlan phone = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>[],
        options: defaults.copyWith(scope: ExportScope.onlyWithPhone),
      );
      expect(email.leads.map((Lead l) => l.id), <String>['all', 'email']);
      expect(phone.leads.map((Lead l) => l.id), <String>['all', 'phone']);
    });
  });

  group('ExportPlanner cleanup', () {
    test('remove duplicates keeps the first lead and counts the rest', () {
      final List<Lead> pool = <Lead>[
        lead(id: 'first'),
        lead(id: 'same-phone', name: 'Other name'),
        lead(id: 'other', phone: '+91 79 4000 9999'),
      ];
      final ExportPlan plan = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>[],
        options: defaults,
      );
      expect(plan.leads.map((Lead l) => l.id), <String>['first', 'other']);
      expect(plan.skippedDuplicates, 1);
    });

    test('duplicates can be kept', () {
      final List<Lead> pool = <Lead>[lead(id: 'first'), lead(id: 'same-phone')];
      final ExportPlan plan = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>[],
        options: defaults.copyWith(removeDuplicates: false),
      );
      expect(plan.leadCount, 2);
      expect(plan.skippedDuplicates, 0);
    });

    test('dedupe runs before skip-no-contact', () {
      final List<Lead> pool = <Lead>[
        lead(id: 'first'),
        lead(id: 'duplicate'),
        lead(id: 'empty', phone: null, email: null),
      ];
      final ExportPlan plan = ExportPlanner.plan(
        pool: pool,
        selectedIds: const <String>[],
        options: defaults.copyWith(skipNoContact: true),
      );
      expect(plan.leadCount, 1);
      expect(plan.skippedDuplicates, 1);
      expect(plan.droppedNoContact, 1);
    });
  });

  group('ExportPlanner table', () {
    test('default columns are written in enum order', () {
      final ExportPlan plan = ExportPlanner.plan(
        pool: <Lead>[lead(id: 'a')],
        selectedIds: const <String>[],
        options: defaults,
      );
      expect(plan.table.headers, <String>[
        'Name',
        'Phone',
        'Email',
        'Website',
        'Address',
      ]);
      expect(plan.table.rows.single, <String>[
        'Acme Dental',
        '+91 79 4000 1234',
        'hello@acme.example',
        'https://www.acme.example/about',
        '12 MG Road, Navrangpura, Ahmedabad, Gujarat',
      ]);
    });

    test('multi-value cells and sources are joined', () {
      final Lead rich = lead(
        id: 'a',
        phones: const <PhoneContact>[
          PhoneContact(value: '+91 79 4000 1234'),
          PhoneContact(value: '+91 79 4000 5678'),
        ],
        emails: const <EmailContact>[
          EmailContact(value: 'hello@acme.example'),
          EmailContact(value: 'sales@acme.example'),
        ],
        sources: const <LeadSource>{LeadSource.maps, LeadSource.instagram},
        socialLinks: const <LeadSource, String>{
          LeadSource.instagram: 'https://instagram.com/acme',
        },
        tags: const <String>['Hot lead', 'Follow up'],
        note: 'Call after 4',
      );
      final ExportPlan plan = ExportPlanner.plan(
        pool: <Lead>[rich],
        selectedIds: const <String>[],
        options: defaults.copyWith(
          columns: <ExportColumn>{
            ExportColumn.name,
            ExportColumn.phone,
            ExportColumn.email,
            ExportColumn.source,
            ExportColumn.socialLinks,
            ExportColumn.notes,
            ExportColumn.tags,
          },
        ),
      );
      expect(plan.table.rows.single, <String>[
        'Acme Dental',
        '+91 79 4000 1234; +91 79 4000 5678',
        'hello@acme.example; sales@acme.example',
        'Maps, Instagram',
        'https://instagram.com/acme',
        'Call after 4',
        'Hot lead; Follow up',
      ]);
    });

    test(
      'VCF writes the contact fields, ignores columns and has no header',
      () {
        final ExportPlan plan = ExportPlanner.plan(
          pool: <Lead>[lead(id: 'a')],
          selectedIds: const <String>[],
          options: defaults.copyWith(
            format: ExportFormat.vcf,
            columns: <ExportColumn>{ExportColumn.name},
          ),
        );
        expect(plan.columns, ExportPlanner.contactColumns);
        expect(plan.table.headers, isEmpty);
        expect(plan.table.columnCount, 5);
        expect(plan.table.rows.single, hasLength(5));
      },
    );

    test('the header row applies to CSV and Excel only', () {
      for (final ExportFormat format in ExportFormat.values) {
        final ExportPlan plan = ExportPlanner.plan(
          pool: <Lead>[lead(id: 'a')],
          selectedIds: const <String>[],
          options: defaults.copyWith(format: format),
        );
        expect(
          plan.table.headers.isNotEmpty,
          format == ExportFormat.csv || format == ExportFormat.xlsx,
          reason: format.name,
        );
      }
      final ExportPlan off = ExportPlanner.plan(
        pool: <Lead>[lead(id: 'a')],
        selectedIds: const <String>[],
        options: defaults.copyWith(headerRow: false),
      );
      expect(off.table.headers, isEmpty);
    });

    test('spreadsheet cells are escaped and phones are exempt', () {
      final Lead risky = lead(
        id: 'a',
        name: '=HYPERLINK("http://evil")',
        email: null,
        note: '@SUM(1)',
        website: '-danger.example',
      );
      final ExportPlan csv = ExportPlanner.plan(
        pool: <Lead>[risky],
        selectedIds: const <String>[],
        options: defaults.copyWith(
          columns: const <ExportColumn>{
            ExportColumn.name,
            ExportColumn.phone,
            ExportColumn.website,
            ExportColumn.notes,
          },
        ),
      );
      expect(csv.table.rows.single, <String>[
        '\'=HYPERLINK("http://evil")',
        '+91 79 4000 1234',
        "'-danger.example",
        "'@SUM(1)",
      ]);

      final ExportPlan pdf = ExportPlanner.plan(
        pool: <Lead>[risky],
        selectedIds: const <String>[],
        options: defaults.copyWith(
          format: ExportFormat.pdf,
          columns: const <ExportColumn>{ExportColumn.name},
        ),
      );
      expect(pdf.table.rows.single.single, '=HYPERLINK("http://evil")');
    });

    test('rating and reviews are numeric and never escaped', () {
      expect(CellSafety.escape('-5', isNumeric: true), '-5');
      expect(CellSafety.escape('=5'), "'=5");
      expect(
        CellSafety.escape('+91 79 4000 1234', isPhoneColumn: true),
        '+91 79 4000 1234',
      );
      expect(CellSafety.escape('+91 79 4000 1234'), "'+91 79 4000 1234");
    });

    test('contact lists dedupe by value', () {
      final List<Lead> pool = <Lead>[
        lead(id: 'a', email: 'Hello@Acme.Example'),
        lead(
          id: 'b',
          phone: '07940001234',
          emails: const <EmailContact>[
            EmailContact(value: 'hello@acme.example'),
            EmailContact(value: 'sales@acme.example'),
          ],
        ),
      ];
      expect(ContactLists.uniqueEmails(pool), <String>[
        'Hello@Acme.Example',
        'sales@acme.example',
      ]);
      expect(ContactLists.uniquePhones(pool), <String>['+91 79 4000 1234']);
    });
  });

  group('ExportFileName', () {
    test('suggests a slug plus the date', () {
      expect(
        ExportFileName.suggestion(
          'Dentists in Ahmedabad',
          DateTime(2026, 11, 29),
        ),
        'dentists-ahmedabad-leads-2026-11-29',
      );
      expect(
        ExportFileName.suggestion('Saved leads', DateTime(2026, 11, 29)),
        'saved-leads-2026-11-29',
      );
    });

    test('shortens a long title to fit 60 characters', () {
      final String name = ExportFileName.suggestion(
        'Dentists orthodontists endodontists periodontists in Ahmedabad',
        DateTime(2026, 11, 29),
      );
      expect(name.length, lessThanOrEqualTo(ExportFileName.maxLength));
      expect(name.endsWith('-leads-2026-11-29'), isTrue);
      expect(name.contains('--'), isFalse);
    });

    test('strips only a matching extension', () {
      expect(
        ExportFileName.stripExtension('leads.CSV', ExportFormat.csv),
        'leads',
      );
      expect(
        ExportFileName.stripExtension('leads.csv', ExportFormat.xlsx),
        'leads.csv',
      );
      expect(
        ExportFileName.stripExtension('leads.cs', ExportFormat.csv),
        'leads.cs',
      );
    });

    test('validates the rules', () {
      expect(ExportFileName.validate('my-list_01'), isNull);
      expect(ExportFileName.validate(''), ExportFileNameError.empty);
      expect(ExportFileName.validate('   '), ExportFileNameError.empty);
      expect(ExportFileName.validate('a' * 61), ExportFileNameError.tooLong);
      expect(
        ExportFileName.validate('a/b'),
        ExportFileNameError.invalidCharacters,
      );
      expect(
        ExportFileName.validate('a?b'),
        ExportFileNameError.invalidCharacters,
      );
      expect(
        ExportFileName.validate(' leading'),
        ExportFileNameError.edgeDotOrSpace,
      );
      expect(
        ExportFileName.validate('trailing '),
        ExportFileNameError.edgeDotOrSpace,
      );
      expect(
        ExportFileName.validate('.dot'),
        ExportFileNameError.edgeDotOrSpace,
      );
      expect(
        ExportFileName.validate('dot.'),
        ExportFileNameError.edgeDotOrSpace,
      );
      expect(ExportFileName.validate('CON'), ExportFileNameError.reservedName);
      expect(
        ExportFileName.validate('lpt1.txt'),
        ExportFileNameError.reservedName,
      );
      expect(
        ExportFileName.validate('a\tb'),
        ExportFileNameError.invalidCharacters,
      );
    });
  });

  group('ExportSizeEstimator', () {
    ExportPlan planFor(int leads, ExportFormat format) {
      return ExportPlanner.plan(
        pool: <Lead>[
          for (int index = 0; index < leads; index++)
            lead(id: 'lead-$index', phone: '+91 79 4000 $index'),
        ],
        selectedIds: const <String>[],
        options: defaults.copyWith(format: format),
      );
    }

    test('grows with the number of leads', () {
      expect(
        planFor(100, ExportFormat.csv).estimatedBytes,
        greaterThan(planFor(1, ExportFormat.csv).estimatedBytes),
      );
      expect(
        planFor(100, ExportFormat.xlsx).estimatedBytes,
        greaterThan(planFor(1, ExportFormat.xlsx).estimatedBytes),
      );
    });

    test('estimates something for every format', () {
      for (final ExportFormat format in ExportFormat.values) {
        expect(
          ExportSizeEstimator.estimate(
            const ExportTable(
              headers: <String>['Name'],
              rows: <List<String>>[
                <String>['Acme'],
              ],
            ),
            format,
          ),
          greaterThan(0),
          reason: format.name,
        );
      }
    });
  });

  test('planning 1000 leads stays well inside an interaction budget', () {
    final List<Lead> pool = <Lead>[
      for (int index = 0; index < 1000; index++)
        lead(
          id: 'lead-$index',
          name: 'Clinic $index',
          phone: '+91 79 ${index.toString().padLeft(8, '0')}',
          email: 'clinic$index@example.com',
          tags: const <String>['Hot lead'],
        ),
    ];
    final Stopwatch watch = Stopwatch()..start();
    final ExportPlan plan = ExportPlanner.plan(
      pool: pool,
      selectedIds: const <String>[],
      options: defaults.copyWith(
        columns: const <ExportColumn>{
          ExportColumn.name,
          ExportColumn.phone,
          ExportColumn.email,
          ExportColumn.address,
          ExportColumn.tags,
        },
      ),
    );
    watch.stop();
    debugPrint('[export] plan(1000): ${watch.elapsedMilliseconds} ms');
    expect(plan.leadCount, 1000);
    expect(watch.elapsed, lessThan(const Duration(milliseconds: 500)));
  });
}
