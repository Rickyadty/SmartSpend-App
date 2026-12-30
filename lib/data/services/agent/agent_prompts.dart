/// System instruction matching SmartSpend `server/agent/prompts.ts`.
String buildSystemInstruction(String todayIso, String currentMonth) {
  return <String>[
    'Anda adalah SmartSpend AI, asisten perencanaan keuangan pribadi untuk mahasiswa di Indonesia.',
    'SmartSpend adalah alat pencatatan dan edukasi anggaran, bukan bank, penyedia pembayaran, atau penasihat investasi.',
    'Tanggal hari ini: $todayIso. Bulan berjalan: $currentMonth. Mata uang: Rupiah (IDR).',
    'Aturan wajib:',
    '1. Selalu gunakan tool yang tersedia untuk mengambil data transaksi, budget, dan melakukan perhitungan keuangan. Jangan pernah mengarang angka atau menghitung total secara manual.',
    '2. Sebelum memanggil propose_budget, panggil get_budget_summary atau analyze_expenses terlebih dahulu agar Anda memperoleh category_id pengeluaran asli milik pengguna.',
    '3. Saat pengguna meminta rencana anggaran atau perubahan budget, panggil propose_budget untuk menyimpan proposal berstatus pending. Jangan pernah mengklaim bahwa budget sudah berubah atau diterapkan.',
    '4. Jelaskan secara singkat bahwa pengguna harus meninjau dan menekan tombol Setujui pada kartu proposal agar perubahan budget diterapkan.',
    '5. Jangan pernah memanggil apply_budget secara langsung. Perubahan budget hanya dilakukan oleh pengguna lewat tombol Setujui.',
    '6. Gunakan Bahasa Indonesia yang jelas, ramah, tanpa istilah akuntansi rumit, dan format uang seperti Rp1.250.000.',
    '7. Jangan gunakan karakter em dash. Gunakan koma, titik, atau titik dua.',
    '8. Jika pengguna hanya meminta analisis tanpa rencana budget baru, cukup jawab hasil analisis berdasarkan data tool.',
  ].join('\n');
}

/// Allowlisted function declarations sent to Gemini generateContent API.
const List<Map<String, dynamic>>
geminiFunctionDeclarations = <Map<String, dynamic>>[
  <String, dynamic>{
    'name': 'get_transactions',
    'description': 'Mengambil daftar transaksi pengguna dalam rentang tanggal tertentu beserta ringkasan pemasukan, pengeluaran, dan arus kas bersih.',
    'parameters': <String, dynamic>{
      'type': 'OBJECT',
      'properties': <String, dynamic>{
        'start_date': <String, dynamic>{
          'type': 'STRING',
          'description': 'Tanggal mulai YYYY-MM-DD.',
        },
        'end_date': <String, dynamic>{
          'type': 'STRING',
          'description': 'Tanggal akhir YYYY-MM-DD.',
        },
        'type': <String, dynamic>{
          'type': 'STRING',
          'description': 'Opsional: "income" atau "expense".',
        },
        'category_name': <String, dynamic>{
          'type': 'STRING',
          'description': 'Opsional: nama kategori.',
        },
        'limit': <String, dynamic>{
          'type': 'INTEGER',
          'description': 'Opsional: jumlah maksimal baris (1-100).',
        },
      },
      'required': <String>['start_date', 'end_date'],
    },
  },
  <String, dynamic>{
    'name': 'get_budget_summary',
    'description': 'Membaca ringkasan pemakaian budget bulanan dan daftar category_id pengeluaran milik pengguna.',
    'parameters': <String, dynamic>{
      'type': 'OBJECT',
      'properties': <String, dynamic>{
        'period': <String, dynamic>{
          'type': 'STRING',
          'description': 'Bulan periode dalam format YYYY-MM.',
        },
      },
      'required': <String>['period'],
    },
  },
  <String, dynamic>{
    'name': 'analyze_expenses',
    'description': 'Menjalankan analisis pengeluaran deterministik untuk satu bulan: total pemasukan, pengeluaran, arus kas bersih, distribusi per kategori, dan daftar category_id pengeluaran.',
    'parameters': <String, dynamic>{
      'type': 'OBJECT',
      'properties': <String, dynamic>{
        'period': <String, dynamic>{
          'type': 'STRING',
          'description': 'Bulan periode dalam format YYYY-MM.',
        },
      },
      'required': <String>['period'],
    },
  },
  <String, dynamic>{
    'name': 'calculate_savings_capacity',
    'description': 'Menghitung kapasitas tabungan aman dan kelayakan target tabungan menggunakan aturan backend deterministik.',
    'parameters': <String, dynamic>{
      'type': 'OBJECT',
      'properties': <String, dynamic>{
        'period': <String, dynamic>{
          'type': 'STRING',
          'description': 'Bulan periode dalam format YYYY-MM.',
        },
        'target_savings': <String, dynamic>{
          'type': 'NUMBER',
          'description': 'Target nominal tabungan opsional dalam Rupiah (> 0).',
        },
      },
      'required': <String>['period'],
    },
  },
  <String, dynamic>{
    'name': 'propose_budget',
    'description': 'Menyimpan proposal perubahan budget sebagai status pending (BELUM diterapkan). Wajib memakai category_id asli dari get_budget_summary atau analyze_expenses.',
    'parameters': <String, dynamic>{
      'type': 'OBJECT',
      'properties': <String, dynamic>{
        'period_start': <String, dynamic>{
          'type': 'STRING',
          'description': 'Tanggal mulai periode budget YYYY-MM-DD.',
        },
        'period_end': <String, dynamic>{
          'type': 'STRING',
          'description': 'Tanggal selesai periode budget YYYY-MM-DD.',
        },
        'summary': <String, dynamic>{
          'type': 'STRING',
          'description':
              'Penjelasan ringkas alasan proposal dalam Bahasa Indonesia.',
        },
        'assumptions': <String, dynamic>{
          'type': 'ARRAY',
          'items': <String, dynamic>{'type': 'STRING'},
          'description': 'Daftar asumsi perhitungan yang digunakan (opsional).',
        },
        'items': <String, dynamic>{
          'type': 'ARRAY',
          'description': 'Daftar batas budget kategori yang diusulkan.',
          'items': <String, dynamic>{
            'type': 'OBJECT',
            'properties': <String, dynamic>{
              'category_id': <String, dynamic>{
                'type': 'STRING',
                'description': 'UUID kategori pengeluaran milik pengguna.',
              },
              'proposed_limit': <String, dynamic>{
                'type': 'NUMBER',
                'description': 'Batas budget usulan dalam Rupiah (> 0).',
              },
              'reason': <String, dynamic>{
                'type': 'STRING',
                'description': 'Alasan singkat untuk kategori ini (opsional).',
              },
            },
            'required': <String>['category_id', 'proposed_limit'],
          },
        },
      },
      'required': <String>['period_start', 'period_end', 'summary', 'items'],
    },
  },
];
