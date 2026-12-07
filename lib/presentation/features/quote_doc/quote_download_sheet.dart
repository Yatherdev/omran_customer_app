import 'package:flutter/material.dart';

import 'quote_doc.dart';

// ---------------------------------------------------------------------------
// Download chooser sheet
// ---------------------------------------------------------------------------

class QuoteDownloadSheet extends StatelessWidget {
  const QuoteDownloadSheet({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(String value, String title, String sub, IconData icon) {
      return InkWell(
        onTap: () => Navigator.of(context).pop(value),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 22, color: Q.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Q.ink,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.label,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Q.btnLine,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'تحميل العرض',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Q.ink,
                ),
              ),
            ),
          ),
          row('png', 'صورة كاملة', 'صورة واحدة فيها العرض كله',
              Icons.image_outlined),
          row('pdf', 'PDF', 'صفحات A4 للطباعة', Icons.picture_as_pdf_outlined),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

