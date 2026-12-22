Liquid Glass Effect in Flutter (iOS 26 Style)

A step-by-step guide to building an iOS 26-inspired Liquid Glass interface in Flutter using the oc_liquid_glass package and the Impeller rendering engine (0:01-0:19).

Prerequisites & Warnings
Impeller Required: The oc_liquid_glass package only works with the Impeller rendering engine (0:31-0:38). Verify your Flutter project uses Impeller rather than Skia before building (0:31-0:38).
Subtlety Warning: Keep transparent white colors subtle so background refraction and content remain readable (1:18-1:24).
Setup Instructions
Open pubspec.yaml and add the oc_liquid_glass dependency (0:22-0:28).
Run flutter pub get to fetch the package (0:28-0:30).
Import the package into your Dart file and create a settings object (0:38-0:43).
Configuring Glass Settings
Use the settings object to control how the glass renders light, depth, and surface detail (0:41-0:46):

Refract Strength: Controls how strongly the background bends through the glass and how light bends more or less (0:49-0:51, 1:34-1:40).
Blur Radius (Pixels): Adds depth with blur; increasing the pixel blur radius makes the glass foggier (0:54-0:56, 1:29-1:34).
Spec Strength: Controls how much the glass surface shines (0:56-0:58).
Building Liquid Glass Widgets
Wrap glass elements in OcLiquidGlassGroup to apply shared settings across child elements (1:01-1:14).
Place OcLiquidGlass widgets inside the group to create individual droplets, such as a droplet containing an icon (1:14-1:18).
Apply border radius for rounding and transparent white coloring for a subtle finish (1:18-1:24).
Duplicate droplets, adjust their sizes, or fine-tune the settings to achieve the final iOS 26-style look (1:25-1:48).