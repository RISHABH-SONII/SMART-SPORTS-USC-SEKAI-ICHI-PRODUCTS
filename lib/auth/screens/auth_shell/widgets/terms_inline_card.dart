import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/providers/terms_of_service_provider.dart';
import 'package:smart_sports/shared/widgets/app_download_progress_bar.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class TermsInlineCard extends ConsumerStatefulWidget {
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onAgree;
  final bool isDownloading;
  final double downloadProgress;

  const TermsInlineCard({
    super.key,
    required this.onDownload,
    required this.onCancel,
    required this.onAgree,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
  });

  @override
  ConsumerState<TermsInlineCard> createState() => _TermsInlineCardState();
}

class _TermsInlineCardState extends ConsumerState<TermsInlineCard> {
  final ScrollController _scrollController = ScrollController();
  bool _hasScrolledToBottom = false;
  String? _loadedPdfUrl;
  String? _dynamicHtmlTerms;
  bool _isPdfLoading = false;
  final PdfViewerController _pdfViewerController = PdfViewerController();
  int _pdfTotalPages = 0; // Initialize to 0 so indicator hides until fully loaded
  String? _currentPdfUrl;
  double _pdfScrollPixels = 0.0;
  double _pdfMaxScrollExtent = 1.0;
  double _pdfViewportDimension = 1.0;
  bool _hasAutoRetried = false;
  bool _hasLoadError = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _pdfViewerController.addListener(_onPdfScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIfScrollable();
    });
  }

  void _onPdfScroll() {
    if (mounted) {
      setState(() {
        // Rebuild to update thumb position based on pageNumber
      });
    }
  }

  void _onScroll() {
    if (!_hasScrolledToBottom && _scrollController.hasClients) {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 20) {
        setState(() {
          _hasScrolledToBottom = true;
        });
      }
    }
  }

  void _checkIfScrollable() {
    if (_scrollController.hasClients) {
      if (_scrollController.position.maxScrollExtent <= 0) {
        setState(() {
          _hasScrolledToBottom = true;
        });
      }
    }
  }

  void _scrollUp() {
    final pdfUrl = ref.read(termsOfServiceProvider).value?.pdfUrl;
    if (pdfUrl != null && pdfUrl.isNotEmpty) {
      _pdfViewerController.jumpTo(
        xOffset: 0,
        yOffset: _pdfViewerController.scrollOffset.dy - 100,
      );
      return;
    }

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.offset - 50,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollDown() {
    final pdfUrl = ref.read(termsOfServiceProvider).value?.pdfUrl;
    if (pdfUrl != null && pdfUrl.isNotEmpty) {
      _pdfViewerController.jumpTo(
        xOffset: 0,
        yOffset: _pdfViewerController.scrollOffset.dy + 100,
      );
      // Fallback check in case the jump reaches bottom and onPageChanged is slow
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && !_hasScrolledToBottom) {
          if (_pdfViewerController.pageNumber == _pdfTotalPages) {
            setState(() {
              _hasScrolledToBottom = true;
            });
          }
        }
      });
      return;
    }

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.offset + 50,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    }
  }

  void _onPdfThumbDrag(DragUpdateDetails details) {
    final double trackHeight = 270.0 - 64.0;
    final double thumbHeight = 40.0;
    final double scrollableThumbDistance = trackHeight - thumbHeight;
    if (scrollableThumbDistance <= 0) return;

    // Calculate a speed multiplier based on pages, but clamp it
    // so it doesn't become uncontrollable/too fast on large PDFs.
    double speedMultiplier = (_pdfTotalPages * 300.0) / scrollableThumbDistance;
    speedMultiplier = speedMultiplier.clamp(
      10.0,
      25.0,
    ); // limits how fast 1 pixel of drag scrolls

    final double yOffsetChange = details.delta.dy * speedMultiplier;

    _pdfViewerController.jumpTo(
      xOffset: _pdfViewerController.scrollOffset.dx, // Maintain current horizontal scroll
      yOffset: _pdfViewerController.scrollOffset.dy + yOffsetChange,
    );
  }

  /*
  void _loadPdfToHtml(String url) async {
    setState(() {
      _isPdfLoading = true;
      _loadedPdfUrl = url;
    });
    
    try {
      final response = await http.get(Uri.parse(url));
      final PdfDocument document = PdfDocument(inputBytes: response.bodyBytes);
      String rawText = PdfTextExtractor(document).extractText();
      document.dispose();
      
      // 1. Remove extraction artifacts (fixing ;o;f, s;o;ftware, etc.)
      String cleanText = rawText.replaceAll(';', '');
      
      // 2. Normalize newlines
      cleanText = cleanText.replaceAll('\r\n', '\n');
      
      // 3. Smart Paragraph Merging (fixes broken sentences, random blank lines, and orphaned bullets)
      List<String> rawLines = cleanText.split('\n');
      List<String> mergedParagraphs = [];
      String currentPara = "";
      bool previousLineWasEmpty = false;
      String orphanedBullet = "";
      
      for (String line in rawLines) {
        String trimmed = line.trim();
        if (trimmed.isEmpty) {
          previousLineWasEmpty = true;
          continue;
        }
        
        // Fix orphaned bullets (e.g., "3." on one line, "2. 1" on the next)
        if (orphanedBullet.isNotEmpty) {
           if (RegExp(r'^[A-Za-z]').hasMatch(trimmed)) {
             trimmed = orphanedBullet + " " + trimmed;
           } else {
             trimmed = orphanedBullet + trimmed;
           }
           orphanedBullet = "";
        }
        
        // Fix spaces inside bullet numbers at the start of the line (e.g. "3.2. 1" -> "3.2.1")
        bool changed = true;
        while (changed) {
          String newTrimmed = trimmed.replaceAllMapped(
            RegExp(r'^(\d+(?:\.\d+)*\.?)\s+(\d+(?:\.\d+)*\.?)'), 
            (match) => '${match.group(1)}${match.group(2)}'
          );
          if (newTrimmed == trimmed) {
            changed = false;
          } else {
            trimmed = newTrimmed;
          }
        }
        
        // Check if THIS line is STILL just an orphaned bullet
        if (trimmed.length <= 15 && RegExp(r'^(\d+(?:\.\d+)*\.?|[A-Za-z]\.|[ivxIVX]+\.)$').hasMatch(trimmed)) {
          orphanedBullet = trimmed;
          continue;
        }
        
        if (currentPara.isEmpty) {
          currentPara = trimmed;
        } else {
          bool startsWithNumber = RegExp(r'^\d+(\.\d+)*\.?').hasMatch(trimmed);
          bool endsWithPunctuation = currentPara.endsWith('.') || currentPara.endsWith(':');
          
          // Start a new paragraph if it's a list item, OR if there was a blank line AND the previous sentence actually finished.
          if (startsWithNumber || (previousLineWasEmpty && endsWithPunctuation)) {
            mergedParagraphs.add(currentPara);
            currentPara = trimmed;
          } else {
            // Join broken lines belonging to the same sentence
            currentPara += " " + trimmed;
          }
        }
        previousLineWasEmpty = false;
      }
      
      if (orphanedBullet.isNotEmpty) {
        if (currentPara.isNotEmpty) mergedParagraphs.add(currentPara);
        currentPara = orphanedBullet;
      }
      
      if (currentPara.isNotEmpty) {
        mergedParagraphs.add(currentPara);
      }
      
      // 4. Generate HTML with basic formatting
      String generatedHtml = "";
      for (String para in mergedParagraphs) {
        // Fix weird kerning spaces from PDF extraction
        para = para.replaceAll('( ', '(').replaceAll(' )', ')')
                   .replaceAll('P latform', 'Platform')
                   .replaceAll('C ommission', 'Commission')
                   .replaceAll('F ees', 'Fees');
                   
        // If it starts with a number (like "1." or "3.1") and doesn't end with a period, it's a heading
        if (RegExp(r'^\d+(\.\d+)*\.?\s+[A-Z]').hasMatch(para) && !para.endsWith('.')) {
          generatedHtml += "<h4>$para</h4>";
        } else {
          generatedHtml += "<p>$para</p>";
        }
      }
      
      if (mounted) {
        setState(() {
          _dynamicHtmlTerms = generatedHtml;
          _isPdfLoading = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _checkIfScrollable();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _dynamicHtmlTerms = "<p>Failed to load terms from PDF.</p>";
          _isPdfLoading = false;
        });
      }
    }
  }
  */

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _pdfViewerController.removeListener(_onPdfScroll);
    _pdfViewerController.dispose();
    super.dispose();
  }

  Widget _buildScrollArrow(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade400, width: 1.5),
          color: Colors.white, // ensure it's visible over PDF
        ),
        child: Icon(icon, size: 20, color: Colors.grey.shade600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final termsState = ref.watch(termsOfServiceProvider);
    // When the provider is refreshing (e.g. after tab switch), don't pass
    // the stale/expired previous URL to SfPdfViewer; show Shimmer instead!
    final bool isRefreshing = termsState.isRefreshing;
    final pdfUrl = isRefreshing ? null : termsState.value?.pdfUrl;

    final double trackHeight = 270.0 - 64.0; // container height - mainAxisMargins
    final double contentHeight = _pdfMaxScrollExtent + _pdfViewportDimension;
    double thumbHeight = (trackHeight * (_pdfViewportDimension / contentHeight)).clamp(
      20.0,
      trackHeight,
    );

    if (pdfUrl != _currentPdfUrl) {
      _currentPdfUrl = pdfUrl;
      _pdfTotalPages = 0; // Reset so scrollbar hides during new loading
      _hasAutoRetried = false;
      _hasLoadError = false;
      _hasScrolledToBottom = false;
    }

    double scrollFraction = 0.0;
    if (pdfUrl != null && pdfUrl.isNotEmpty) {
      if (_pdfTotalPages > 1) {
        int page = _pdfViewerController.pageNumber;
        if (page < 1) page = 1;
        scrollFraction = (page - 1) / (_pdfTotalPages - 1);
      } else {
        // 1-page PDF: Assume it's already fully read since it fits the screen mostly
        scrollFraction = 1.0;
      }
    }

    double thumbTop = 32.0 + (trackHeight - thumbHeight) * scrollFraction;

    /*
    if (pdfUrl != null && pdfUrl.isNotEmpty && pdfUrl != _loadedPdfUrl && !_isPdfLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadPdfToHtml(pdfUrl);
      });
    }
    */

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Terms of Service',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          // Scrollable Text Area with Custom Scrollbar
          Container(
            height: 270,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300, width: 1.0),
              boxShadow: [
                // Outer bottom drop shadow
                BoxShadow(
                  color: Colors.black.withOpacity(0.10), // Medium opacity
                  blurRadius: 8.0, // Medium blur
                  spreadRadius: -1.5,
                  offset: const Offset(0, 6), // Medium offset
                ),
                // Inner shadow trick
                BoxShadow(
                  color: Colors.black.withOpacity(0.08), // Inner shadow base color
                ),
                const BoxShadow(
                  color: Colors.white,
                  spreadRadius: -2.0,
                  blurRadius: 5.0,
                  offset: Offset(0, 2), // Gives a slight top inner shadow direction
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  Positioned.fill(
                    key: const ValueKey('pdf_positioned_container'),
                    child: _buildPdfContent(pdfUrl),
                  ),

                  // Track line
                  if (pdfUrl != null && pdfUrl.isNotEmpty && _pdfTotalPages > 0)
                    Positioned(
                      top: 32,
                      bottom: 32,
                      right: 14, // Center aligns at right: 16 (14 + width/2)
                      child: Container(
                        width: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                  // Custom Thumb for PDF
                  if (pdfUrl != null && pdfUrl.isNotEmpty && _pdfTotalPages > 0)
                    Positioned(
                      top: thumbTop,
                      right:
                          4, // 4 to align with center of 24px wrapper width (24/2 + 4 = 16 center)
                      child: GestureDetector(
                        onVerticalDragUpdate: _onPdfThumbDrag,
                        child: Container(
                          width: 24, // Wider hit area for easy grabbing
                          height: thumbHeight,
                          color: Colors.transparent, // Required for gesture hit testing
                          alignment: Alignment.center, // Centers the actual 12px thumb
                          child: Container(
                            width: 10, // Reduced thumb thickness
                            height: thumbHeight,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade700,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Up Arrow
                  if (pdfUrl != null && pdfUrl.isNotEmpty && _pdfTotalPages > 0)
                    Positioned(
                      top: 8,
                      right: 4, // width is 24, so center is 4 + 12 = 16
                      child: _buildScrollArrow(Icons.keyboard_arrow_up, _scrollUp),
                    ),

                  // Down Arrow
                  if (pdfUrl != null && pdfUrl.isNotEmpty && _pdfTotalPages > 0)
                    Positioned(
                      bottom: 8,
                      right: 4,
                      child: _buildScrollArrow(Icons.keyboard_arrow_down, _scrollDown),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Action Buttons
          Row(
            children: [
              Expanded(
                child: widget.isDownloading
                    ? AppDownloadProgressBar(
                        progress: widget.downloadProgress,
                        height: 38,
                        borderRadius: 24,
                        backgroundColor: const Color(0xFFEFE2E0),
                        borderColor: Colors.transparent,
                        gradient: AppTheme.darkNavyGradient,
                        showText: false,
                      )
                    : _buildButton(
                        label: 'Download',
                        backgroundColor: const Color(0xFFEFE2E0),
                        textColor: Colors.black,
                        onPressed: widget.onDownload,
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildButton(
                  label: 'Cancel',
                  backgroundColor: const Color(0xFFEFE2E0),
                  textColor: Colors.black,
                  onPressed: widget.onCancel,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildButton(
                  label: 'Agree',
                  backgroundColor: AppTheme.onboardingActiveNavy,
                  textColor: Colors.white,
                  onPressed: _hasScrolledToBottom ? widget.onAgree : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPdfContent(String? pdfUrl) {
    if (_hasLoadError) {
      return _buildErrorState();
    }
    if (pdfUrl != null && pdfUrl.isNotEmpty) {
      return _buildPdfViewer(pdfUrl);
    }
    return _buildShimmerLoading();
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.refresh_rounded,
              size: 38,
              color: Colors.grey.shade600,
            ),
            const SizedBox(height: 8),
            const Text(
              'Terms link expired or failed to load',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.onboardingActiveNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text(
                'Reload Terms',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () {
                _hasAutoRetried = false;
                setState(() {
                  _hasLoadError = false;
                });
                ref.invalidate(termsOfServiceProvider);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfViewer(String pdfUrl) {
    return Padding(
      padding: EdgeInsets.only(
        left: 0,
        right: _pdfTotalPages > 0 ? 32 : 0, // leave space for arrows only after loaded
        top: 5,
        bottom: 2,
      ),
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          if (notification.metrics.axis == Axis.vertical) {
            setState(() {
              _pdfScrollPixels = notification.metrics.pixels;
              _pdfMaxScrollExtent = notification.metrics.maxScrollExtent > 0
                  ? notification.metrics.maxScrollExtent
                  : 1.0;
              _pdfViewportDimension = notification.metrics.viewportDimension > 0
                  ? notification.metrics.viewportDimension
                  : 1.0;
            });
            if (!_hasScrolledToBottom) {
              if (notification.metrics.maxScrollExtent > 0 &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 20) {
                setState(() {
                  _hasScrolledToBottom = true;
                });
              }
            }
          }
          return false; // let it bubble
        },
        child: SfPdfViewer.network(
          pdfUrl,
          key: ValueKey(pdfUrl),
          controller: _pdfViewerController,
          initialZoomLevel: 1.15, // Zoom in slightly to cut out PDF white margins
          initialScrollOffset: const Offset(24, 35),
          canShowScrollHead: false,
          canShowScrollStatus: false,
          enableDoubleTapZooming: true,
          onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
            debugPrint(
              'SfPdfViewer load failed: ${details.error}, ${details.description}',
            );
            if (mounted) {
              if (!_hasAutoRetried) {
                _hasAutoRetried = true;
                // Auto-retry once by fetching a fresh URL from the API
                ref.invalidate(termsOfServiceProvider);
                return;
              }

              setState(() {
                _hasLoadError = true;
              });

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Failed to load Terms PDF. Tap Reload to try again.',
                  ),
                  backgroundColor: Colors.red.shade700,
                  action: SnackBarAction(
                    label: 'Reload',
                    textColor: Colors.white,
                    onPressed: () {
                      _hasAutoRetried = false;
                      setState(() {
                        _hasLoadError = false;
                      });
                      ref.invalidate(termsOfServiceProvider);
                    },
                  ),
                ),
              );
            }
          },
          onDocumentLoaded: (PdfDocumentLoadedDetails details) {
            // Delay showing the scrollbar to allow the PDF to actually paint on screen
            Future.delayed(const Duration(milliseconds: 800), () {
              if (mounted) {
                setState(() {
                  _pdfTotalPages = details.document.pages.count;
                });
              }
            });

            // Jump slightly to hide the PDF's top white margin for a cleaner initial look
            Future.delayed(const Duration(milliseconds: 50), () {
              if (mounted && _pdfViewerController.scrollOffset.dy < 10) {
                _pdfViewerController.jumpTo(
                  xOffset: 24, // Hides left margin by shifting text left
                  yOffset: 35,
                );
              }
            });

            // Fallback: If document fits screen without scrolling
            if (details.document.pages.count <= 1) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted && !_hasScrolledToBottom) {
                  setState(() {
                    _hasScrolledToBottom = true;
                  });
                }
              });
            }
          },
          onPageChanged: (PdfPageChangedDetails details) {
            if (details.newPageNumber >= _pdfTotalPages) {
              if (mounted && !_hasScrolledToBottom) {
                setState(() {
                  _hasScrolledToBottom = true;
                });
              }
            }
          },
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 150, height: 18, color: Colors.white),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              height: 12,
              color: Colors.white,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 12,
              color: Colors.white,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 12,
              color: Colors.white,
            ),
            const SizedBox(height: 8),
            Container(width: 200, height: 12, color: Colors.white),
            const SizedBox(height: 24),
            Container(width: 120, height: 16, color: Colors.white),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              height: 12,
              color: Colors.white,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 12,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton({
    required String label,
    required Color backgroundColor,
    required Color textColor,
    VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: textColor,
        disabledBackgroundColor: backgroundColor.withOpacity(0.7),
        disabledForegroundColor: textColor.withOpacity(0.7),
        elevation: 1,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      child: isLoading
          ? SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(textColor),
              ),
            )
          : Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Work Sans',
                fontSize: 12, // Adjusting 24px to standard logical size
                fontWeight: FontWeight.w600,
                height: 1.0,
                color: textColor,
              ),
            ),
    );
  }
}
