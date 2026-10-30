import 'package:flutter/material.dart';
import 'book_cover_image.dart';

class BookCover3D extends StatelessWidget {
  final double width;
  final double height;
  final String? coverUrl;
  final String? title;

  const BookCover3D({
    super.key,
    this.width = 170,
    this.height = 245,
    this.coverUrl,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(4),
            bottomLeft: Radius.circular(4),
            topRight: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
          boxShadow: [
            // Deep ambient and directional drop shadow
            BoxShadow(
              color: Color(0x24000000),
              blurRadius: 26,
              offset: Offset(12, 16),
              spreadRadius: -2,
            ),
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 10,
              offset: Offset(4, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            bottomLeft: Radius.circular(4),
            topRight: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Cover image or base gradient
              if (coverUrl != null && coverUrl!.isNotEmpty)
                BookCoverImage(
                  imageUrl: coverUrl,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  fallbackTitle: title,
                  borderRadius: BorderRadius.zero,
                )
              else
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0xFFE4E0D9),
                        Color(0xFFF3EFE9),
                        Color(0xFFFBF9F5),
                        Colors.white,
                        Color(0xFFF5F2EB),
                      ],
                      stops: [0.0, 0.08, 0.15, 0.96, 1.0],
                    ),
                  ),
                ),

              // Spine subtle shadow overlay across left side
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 18,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0x33000000),
                        Color(0x05000000),
                        Color(0x00000000),
                      ],
                    ),
                  ),
                ),
              ),

              // Book Spine Ridge & Crease Effect
              Positioned(
                left: 14,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 1.5,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x28000000),
                        Color(0x40000000),
                        Color(0x28000000),
                      ],
                    ),
                  ),
                ),
              ),

              // Spine highlight line adjacent to crease
              Positioned(
                left: 15.5,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 1.5,
                  color: const Color(0x66FFFFFF),
                ),
              ),

              // Subtle page edge highlight on the right
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 3.5,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0x15000000),
                        Color(0x35000000),
                      ],
                    ),
                  ),
                ),
              ),

              // Top and bottom edge highlights
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1.5,
                child: Container(color: const Color(0x88FFFFFF)),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 1.5,
                child: Container(color: const Color(0x25000000)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
