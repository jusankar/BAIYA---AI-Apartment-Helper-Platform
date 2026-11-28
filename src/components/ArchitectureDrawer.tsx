import React, { useState, useEffect } from 'react';
import { ARCHITECTURE_OVERVIEW } from '../data/flutterDeliverables';
import {
  X,
  Code2,
  FolderTree,
  GitBranch,
  Database,
  Download,
  Copy,
  Check,
  FileCode,
} from 'lucide-react';

interface ArchitectureDrawerProps {
  isOpen: boolean;
  onClose: () => void;
}

interface FlutterProjectFile {
  path: string;
  content: string;
}

export const ArchitectureDrawer: React.FC<ArchitectureDrawerProps> = ({
  isOpen,
  onClose,
}) => {
  const [activeDocTab, setActiveDocTab] = useState<
    'files' | 'structure' | 'navigation' | 'schema'
  >('files');
  const [projectFiles, setProjectFiles] = useState<FlutterProjectFile[]>([]);
  const [selectedFilePath, setSelectedFilePath] = useState<string>(
    'flutter_app/lib/main.dart'
  );
  const [copied, setCopied] = useState<boolean>(false);

  useEffect(() => {
    if (!isOpen) return;
    fetch('/api/flutter/project')
      .then((r) => r.json())
      .then((data) => {
        if (Array.isArray(data.files) && data.files.length > 0) {
          setProjectFiles(data.files);
          const hasMain = data.files.some(
            (f: FlutterProjectFile) => f.path === 'flutter_app/lib/main.dart'
          );
          if (!hasMain) {
            setSelectedFilePath(data.files[0].path);
          }
        }
      })
      .catch(() => {});
  }, [isOpen]);

  if (!isOpen) return null;

  const activeFile =
    projectFiles.find((f) => f.path === selectedFilePath) || projectFiles[0];

  const handleCopyFile = () => {
    if (!activeFile) return;
    navigator.clipboard.writeText(activeFile.content);
    setCopied(true);
    window.setTimeout(() => setCopied(false), 2000);
  };

  const handleDownloadFullFlutterBundle = () => {
    const bundleContent = projectFiles
      .map(
        (f) =>
          `// ============================================================================\n// FILE: ${f.path}\n// ============================================================================\n\n${f.content}\n`
      )
      .join('\n\n');

    const blob = new Blob([bundleContent], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'BAIYA_Flutter_Dart_Complete_Source.txt';
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  };

  return (
    <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm flex items-center justify-center p-4">
      <div className="bg-white border border-slate-200 rounded-2xl max-w-6xl w-full max-h-[90vh] flex flex-col overflow-hidden shadow-xl">
        <div className="px-6 py-4 border-b border-slate-200 flex flex-wrap items-center justify-between gap-3">
          <div>
            <h2 className="text-lg font-bold text-slate-900">
              Native Flutter / Dart Mobile Codebase (/flutter_app)
            </h2>
            <p className="text-xs text-slate-500">
              Complete Android & iOS Flutter Material 3 project with Riverpod, GoRouter, Firestore & Cloud Functions (Not a PWA)
            </p>
          </div>
          <div className="flex items-center gap-2">
            <button
              onClick={handleDownloadFullFlutterBundle}
              className="min-h-[40px] px-3.5 py-2 bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-bold rounded-xl flex items-center gap-1.5"
            >
              <Download className="w-4 h-4" />
              <span>Download All Flutter Files ({projectFiles.length})</span>
            </button>
            <button
              onClick={onClose}
              className="min-h-[40px] min-w-[40px] rounded-xl bg-slate-100 hover:bg-slate-200 flex items-center justify-center text-slate-700"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        <div className="px-6 py-2.5 bg-slate-50 border-b border-slate-200 flex items-center gap-2 overflow-x-auto">
          <button
            onClick={() => setActiveDocTab('files')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeDocTab === 'files'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <Code2 className="w-3.5 h-3.5" />
            <span>Flutter Project Files ({projectFiles.length})</span>
          </button>
          <button
            onClick={() => setActiveDocTab('structure')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeDocTab === 'structure'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <FolderTree className="w-3.5 h-3.5" />
            <span>Clean Architecture Folder Tree</span>
          </button>
          <button
            onClick={() => setActiveDocTab('navigation')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeDocTab === 'navigation'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <GitBranch className="w-3.5 h-3.5" />
            <span>Role Navigation & AI Pricing Flow</span>
          </button>
          <button
            onClick={() => setActiveDocTab('schema')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold flex items-center gap-1.5 whitespace-nowrap ${
              activeDocTab === 'schema'
                ? 'bg-slate-900 text-white'
                : 'text-slate-600 hover:bg-slate-200'
            }`}
          >
            <Database className="w-3.5 h-3.5" />
            <span>Firestore Collections & Security Rules</span>
          </button>
        </div>

        <div className="flex-1 overflow-hidden flex flex-col md:flex-row">
          {activeDocTab === 'files' ? (
            <>
              {/* Left File Tree Sidebar */}
              <div className="w-full md:w-72 border-b md:border-b-0 md:border-r border-slate-200 bg-slate-50 p-3 overflow-y-auto max-h-48 md:max-h-none">
                <div className="text-[11px] font-bold text-slate-500 uppercase px-2 mb-2">
                  Workspace /flutter_app/
                </div>
                <div className="space-y-1">
                  {projectFiles.map((file) => (
                    <button
                      key={file.path}
                      onClick={() => setSelectedFilePath(file.path)}
                      className={`w-full px-2.5 py-2 rounded-lg text-left text-xs font-mono flex items-center gap-2 truncate transition-colors ${
                        activeFile?.path === file.path
                          ? 'bg-slate-900 text-white font-semibold'
                          : 'text-slate-700 hover:bg-slate-200/70'
                      }`}
                    >
                      <FileCode className="w-3.5 h-3.5 shrink-0" />
                      <span className="truncate">
                        {file.path.replace('flutter_app/', '')}
                      </span>
                    </button>
                  ))}
                </div>
              </div>

              {/* Right Code Viewer */}
              <div className="flex-1 flex flex-col overflow-hidden bg-slate-950 text-slate-100">
                <div className="px-4 py-2.5 bg-slate-900 border-b border-slate-800 flex items-center justify-between">
                  <span className="text-xs font-mono text-slate-300">
                    /{activeFile?.path}
                  </span>
                  <button
                    onClick={handleCopyFile}
                    className="px-3 py-1 bg-slate-800 hover:bg-slate-700 text-slate-200 rounded-lg text-xs font-semibold flex items-center gap-1.5"
                  >
                    {copied ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-400" />
                        <span>Copied</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>Copy File</span>
                      </>
                    )}
                  </button>
                </div>
                <pre className="p-4 text-xs font-mono overflow-auto flex-1 leading-relaxed">
                  {activeFile?.content || ARCHITECTURE_OVERVIEW.flutterMainDart}
                </pre>
              </div>
            </>
          ) : (
            <div className="p-6 overflow-y-auto flex-1">
              {activeDocTab === 'structure' && (
                <pre className="text-xs font-mono bg-slate-950 text-slate-100 p-4 rounded-xl overflow-x-auto leading-relaxed">
                  {ARCHITECTURE_OVERVIEW.folderStructure}
                </pre>
              )}
              {activeDocTab === 'navigation' && (
                <pre className="text-xs font-mono bg-slate-950 text-slate-100 p-4 rounded-xl overflow-x-auto leading-relaxed">
                  {ARCHITECTURE_OVERVIEW.navigationFlow}
                </pre>
              )}
              {activeDocTab === 'schema' && (
                <div className="space-y-3 text-xs text-slate-700">
                  <p className="font-semibold text-slate-900">
                    Provisioned Cloud Firestore Collections (Deployed with Zero-Trust ABAC Rules):
                  </p>
                  <ul className="space-y-2 font-mono bg-slate-50 p-4 rounded-xl border border-slate-200">
                    <li>• /users/&#123;userId&#125; — Role-based profiles (baiya, house_owner, admin)</li>
                    <li>• /apartments/&#123;apartmentId&#125; — Multi-apartment configuration & assigned Baiya</li>
                    <li>• /houses/&#123;houseId&#125; — Door-number grid units with live 5-color status</li>
                    <li>• /work_orders/&#123;workOrderId&#125; — Multilingual requests, AI assessment & pricing</li>
                    <li>• /work_order_history/&#123;historyId&#125; — Complete timestamped audit logs</li>
                    <li>• /pricing_rules/&#123;ruleId&#125; — Versioned dynamic pricing & platform fee models</li>
                    <li>• /baiya_settlements/&#123;settlementId&#125; — Monthly Baiya earnings statements</li>
                    <li>• /owner_bills/&#123;billId&#125; — Monthly House Owner service billing</li>
                    <li>• /notifications/&#123;notificationId&#125; — Role-targeted real-time notifications</li>
                  </ul>
                </div>
              )}
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
