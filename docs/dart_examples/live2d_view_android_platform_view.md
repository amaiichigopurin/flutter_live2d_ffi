      return PlatformViewLink(
        viewType: Live2D.kViewName,
        surfaceFactory: (context, controller) {
          return AndroidViewSurface(
            controller: controller as AndroidViewController,
            gestureRecognizers: _resolveGestureRecognizers(),
            hitTestBehavior: _hitTestBehavior,
          );
        },
        onCreatePlatformView: (params) {
          if (widget.useHybridComposition) {
            return PlatformViewsService.initSurfaceAndroidView(
              id: params.id,
              viewType: Live2D.kViewName,
              layoutDirection: TextDirection.ltr,
            )
              ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
              ..addOnPlatformViewCreatedListener((id) {
                _onPlatformViewCreated();
              });
          } else {
            return PlatformViewsService.initAndroidView(
              id: params.id,
              viewType: Live2D.kViewName,
              layoutDirection: TextDirection.ltr,
            )
              ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
              ..addOnPlatformViewCreatedListener((id) {
                _onPlatformViewCreated();
              });
          }
        },
      );