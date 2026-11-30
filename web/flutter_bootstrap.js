{{flutter_js}}
{{flutter_build_config}}

const forceSoftwareRendering =
  new URLSearchParams(window.location.search).get('softwareRendering') === '1';

_flutter.loader.load({
  config: { canvasKitForceCpuOnly: forceSoftwareRendering },
});
