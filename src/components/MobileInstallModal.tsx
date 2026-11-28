import React, { useState } from 'react';
import { usePWAInstall } from '../hooks/usePWAInstall';
import { ARCHITECTURE_OVERVIEW } from '../data/flutterDeliverables';
import {
  Smartphone,
  Usb,
  Download,
  Copy,
  Check,
  X,
  Terminal,
  ExternalLink,
} from 'lucide-react';

interface MobileInstallModalProps {
  isOpen: boolean;
  onClose: () => void;
}

export const MobileInstallModal: React.FC<MobileInstallModalProps> = ({
  isOpen,
  onClose,
}) => {
  const { isInstallable, isInstalled, isIOS, install } = usePWAInstall();
  const [activeTab, setActiveTab] = useState<'usb_adb' | 'pwa_instant' | 'flutter_apk'>('usb_adb');
  const [copiedKey, setCopiedKey] = useState<string | null>(null);

  if (!isOpen) return null;

  const sharedUrl =
    typeof window !== 'undefined' ? window.location.origin : 'https://ais-pre-dlj3l4rf2dbqskdq2zbba2-236723801382.asia-southeast1.run.app';

  const copyText = (key: string, text: string) => {
    navigator.clipboard.writeText(text);
    setCopiedKey(key);
    window.setTimeout(() => setCopiedKey(null), 2000);
  };

  const capacitorCommands = `# 1. On your laptop terminal, inside the downloaded project folder:
npm install
npm install @capacitor/core @capacitor/cli @capacitor/android
npx cap init "BAIYA" "com.baiya.apartment" --web-dir dist

# 2. Build the web assets and generate the native Android project:
npm run build
npx cap add android
npx cap sync android

# 3. Connect your Android phone via USB (with USB Debugging ON) and install directly:
npx cap run android

# OR build a standalone APK file and push via ADB to your connected phone:
cd android && ./gradlew assembleDebug
adb install app/build/outputs/apk/debug/app-debug.apk`;

  const usbPortForwardSteps = `# Test Local Laptop Server Directly on USB-Connected Android Phone:
# 1. Connect your Android phone to your laptop via USB cable.
# 2. On your phone: Settings -> Developer Options -> Enable "USB Debugging".
# 3. On your laptop Chrome browser, open:
chrome://inspect/#devices

# 4. Click "Port forwarding...", add Port: 3000 -> localhost:3000, and check "Enable port forwarding".
# 5. Open Chrome on your phone and visit:
http://localhost:3000
# 6. Tap the browser menu (⋮) -> "Install App" / "Add to Home Screen".`;

  const flutterUsbCommands = `# 1. Create a new Flutter project on your laptop:
flutter create --org com.baiya baiya_mobile
cd baiya_mobile

# 2. Install Firebase & Riverpod dependencies:
flutter pub add flutter_riverpod go_router firebase_core firebase_auth cloud_firestore geolocator record audioplayers

# 3. Replace lib/main.dart with the downloaded BAIYA main.dart file.
# 4. Verify your USB-connected phone is detected:
flutter devices

# 5. Install and launch directly onto your USB-connected phone:
flutter run

# 6. Or build a release APK and install via ADB:
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk`;

  const handleDownloadFlutterMain = () => {
    const blob = new Blob([ARCHITECTURE_OVERVIEW.flutterMainDart], {
      type: 'text/plain;charset=utf-8',
    });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'main.dart';
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  };

  return (
    <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm flex items-center justify-center p-4">
      <div className="bg-white border border-slate-200 rounded-2xl max-w-3xl w-full max-h-[90vh] flex flex-col overflow-hidden shadow-xl">
        {/* Header */}
        <div className="px-6 py-4 border-b border-slate-200 flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <Smartphone className="w-5 h-5 text-slate-900" />
            <div>
              <h2 className="text-lg font-bold text-slate-900">
                Deploy & Install BAIYA to Your Mobile Phone
              </h2>
              <p className="text-xs text-slate-500">
                Install directly via USB Cable (`adb install` / Capacitor / Flutter) or 1-Tap Mobile PWA
              </p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="min-h-[40px] min-w-[40px] rounded-xl bg-slate-100 hover:bg-slate-200 flex items-center justify-center text-slate-700"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Method Tabs */}
        <div className="px-6 py-2.5 bg-slate-50 border-b border-slate-200 flex items-center gap-2 overflow-x-auto">
          <button
            onClick={() => setActiveTab('usb_adb')}
            className={`min-h-[38px] px-3.5 py-1.5 rounded-xl text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeTab === 'usb_adb'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <Usb className="w-3.5 h-3.5" />
            <span>Method 1: USB Cable to Phone (APK & Port Forwarding)</span>
          </button>
          <button
            onClick={() => setActiveTab('pwa_instant')}
            className={`min-h-[38px] px-3.5 py-1.5 rounded-xl text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeTab === 'pwa_instant'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <Smartphone className="w-3.5 h-3.5" />
            <span>Method 2: Instant Mobile Install (No Cable Needed)</span>
          </button>
          <button
            onClick={() => setActiveTab('flutter_apk')}
            className={`min-h-[38px] px-3.5 py-1.5 rounded-xl text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeTab === 'flutter_apk'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <Terminal className="w-3.5 h-3.5" />
            <span>Method 3: Flutter Native USB Build</span>
          </button>
        </div>

        {/* Body */}
        <div className="p-6 overflow-y-auto flex-1 space-y-5 text-sm">
          {activeTab === 'usb_adb' && (
            <div className="space-y-5">
              <div className="p-4 bg-slate-50 border border-slate-200 rounded-xl space-y-2">
                <div className="font-bold text-slate-900">
                  Prerequisite: Enable USB Debugging on Your Mobile
                </div>
                <ol className="list-decimal list-inside text-xs text-slate-700 space-y-1">
                  <li>
                    On your Android phone, open <strong>Settings → About Phone</strong> and tap <strong>Build Number</strong> 7 times.
                  </li>
                  <li>
                    Go to <strong>Settings → System → Developer Options</strong> and turn on <strong>USB Debugging</strong>.
                  </li>
                  <li>
                    Plug your phone into your laptop with a USB cable and tap <strong>Allow</strong> on the phone prompt.
                  </li>
                </ol>
              </div>

              <div>
                <div className="flex items-center justify-between mb-2">
                  <span className="text-xs font-bold text-slate-900">
                    Option A: Build & Install Native Android APK via USB (Capacitor + ADB)
                  </span>
                  <button
                    onClick={() => copyText('cap', capacitorCommands)}
                    className="px-2.5 py-1 bg-slate-100 hover:bg-slate-200 rounded-lg text-xs font-semibold flex items-center gap-1"
                  >
                    {copiedKey === 'cap' ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-600" />
                        <span>Copied</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>Copy Commands</span>
                      </>
                    )}
                  </button>
                </div>
                <pre className="text-xs font-mono bg-slate-950 text-slate-100 p-4 rounded-xl overflow-x-auto leading-relaxed">
                  {capacitorCommands}
                </pre>
              </div>

              <div>
                <div className="flex items-center justify-between mb-2">
                  <span className="text-xs font-bold text-slate-900">
                    Option B: Run via USB Chrome Port Forwarding (Zero APK Build Wait)
                  </span>
                  <button
                    onClick={() => copyText('usb_pf', usbPortForwardSteps)}
                    className="px-2.5 py-1 bg-slate-100 hover:bg-slate-200 rounded-lg text-xs font-semibold flex items-center gap-1"
                  >
                    {copiedKey === 'usb_pf' ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-600" />
                        <span>Copied</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>Copy Steps</span>
                      </>
                    )}
                  </button>
                </div>
                <pre className="text-xs font-mono bg-slate-950 text-slate-100 p-4 rounded-xl overflow-x-auto leading-relaxed">
                  {usbPortForwardSteps}
                </pre>
              </div>
            </div>
          )}

          {activeTab === 'pwa_instant' && (
            <div className="space-y-5">
              <div className="p-5 bg-slate-50 border border-slate-200 rounded-2xl space-y-3">
                <h3 className="text-base font-bold text-slate-900">
                  Install BAIYA Directly as a Standalone Mobile App (PWA)
                </h3>
                <p className="text-xs text-slate-600">
                  BAIYA is configured with a full Web App Manifest, Service Worker, and home-screen icons so it runs full-screen (`standalone`) on Android and iPhone just like a native app.
                </p>

                {isInstalled ? (
                  <div className="p-3 bg-emerald-50 border border-emerald-300 text-emerald-900 rounded-xl text-xs font-bold">
                    BAIYA is already installed on this device!
                  </div>
                ) : isInstallable ? (
                  <button
                    onClick={install}
                    className="min-h-[48px] px-5 py-3 bg-slate-900 hover:bg-slate-800 text-white text-sm font-bold rounded-xl flex items-center gap-2"
                  >
                    <Download className="w-4 h-4" />
                    <span>Install BAIYA App on This Device Now</span>
                  </button>
                ) : null}

                <div className="pt-2">
                  <div className="text-xs font-bold text-slate-700 mb-1">
                    Open This URL on Your Mobile Phone Browser:
                  </div>
                  <div className="flex items-center gap-2">
                    <input
                      type="text"
                      readOnly
                      value={sharedUrl}
                      className="flex-1 px-3 py-2 bg-white border border-slate-300 rounded-xl text-xs font-mono"
                    />
                    <button
                      onClick={() => copyText('url', sharedUrl)}
                      className="min-h-[38px] px-3 py-2 bg-slate-900 text-white text-xs font-bold rounded-xl flex items-center gap-1"
                    >
                      {copiedKey === 'url' ? (
                        <>
                          <Check className="w-3.5 h-3.5" />
                          <span>Copied</span>
                        </>
                      ) : (
                        <>
                          <Copy className="w-3.5 h-3.5" />
                          <span>Copy URL</span>
                        </>
                      )}
                    </button>
                  </div>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs">
                <div className="p-4 bg-white border border-slate-200 rounded-xl space-y-1.5">
                  <div className="font-bold text-slate-900">On Android (Chrome):</div>
                  <p className="text-slate-600">
                    1. Open the link above in Chrome on your phone.<br />
                    2. Tap the <strong>Install App</strong> button in the top bar (or tap <strong>⋮ → Install app</strong>).<br />
                    3. BAIYA appears on your home screen with its app icon.
                  </p>
                </div>
                <div className="p-4 bg-white border border-slate-200 rounded-xl space-y-1.5">
                  <div className="font-bold text-slate-900">
                    On iPhone / iPad (Safari){isIOS ? ' — Detected' : ''}:
                  </div>
                  <p className="text-slate-600">
                    1. Open the link above in Safari on your iPhone.<br />
                    2. Tap the <strong>Share</strong> icon at the bottom.<br />
                    3. Tap <strong>Add to Home Screen</strong>.
                  </p>
                </div>
              </div>
            </div>
          )}

          {activeTab === 'flutter_apk' && (
            <div className="space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <h3 className="text-sm font-bold text-slate-900">
                    Compile & Push Native Flutter APK via USB (`flutter run`)
                  </h3>
                  <p className="text-xs text-slate-500">
                    Use the Flutter SDK on your laptop to compile and install onto your connected phone.
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <button
                    onClick={handleDownloadFlutterMain}
                    className="min-h-[38px] px-3 py-1.5 bg-slate-900 text-white text-xs font-bold rounded-xl flex items-center gap-1.5"
                  >
                    <Download className="w-3.5 h-3.5" />
                    <span>Download main.dart</span>
                  </button>
                  <button
                    onClick={() => copyText('flutter_cmd', flutterUsbCommands)}
                    className="min-h-[38px] px-3 py-1.5 bg-slate-100 hover:bg-slate-200 text-slate-800 text-xs font-semibold rounded-xl flex items-center gap-1.5"
                  >
                    {copiedKey === 'flutter_cmd' ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-600" />
                        <span>Copied</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>Copy Commands</span>
                      </>
                    )}
                  </button>
                </div>
              </div>

              <pre className="text-xs font-mono bg-slate-950 text-slate-100 p-4 rounded-xl overflow-x-auto leading-relaxed">
                {flutterUsbCommands}
              </pre>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
