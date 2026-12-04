// Privacy and data: consent, what leaves the phone (one thing), an encrypted
// export of the dates, and one control that withdraws consent and deletes all.

import { useRef, useState } from "react";
import { dateKey, fmtLong } from "@/domain/dates";
import { exportBackup, importBackup } from "@/domain/backup";
import { useNav, useToast } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Icon } from "@/ui/Icon";
import { Badge, Button, Field, Group, Overline, Row, TextInput } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";
import { Sheet } from "@/ui/Sheet";

export default function PrivacyPage() {
  const consent = useStore((s) => s.consent);
  const loc = useStore((s) => s.settings.location);
  const cycles = useStore((s) => s.cycles);
  const [mode, setMode] = useState<"export" | "restore" | "delete" | null>(null);

  return (
    <Screen back title="Privacy and data" subtitle="One cycle history, on one phone, in the app’s own storage.">
      <div className="space-y-8">
        <section className="rounded-[28px] bg-card p-6 shadow-card">
          <div className="flex items-center justify-between">
            <Overline>Consent</Overline>
            {consent && <Badge tone="good"><Icon name="check" size={12} stroke={3} /> Recorded</Badge>}
          </div>
          <p className="mt-3 text-[15.5px] leading-relaxed text-ink-2">
            {consent
              ? `You confirmed on ${fmtLong(new Date(consent.at))} that ${consent.kind === "talked" ? "you have talked with her about this" : "she knows Elara exists and is fine with it"}. Elara cannot verify that; it stores your word and the date.`
              : "No consent is recorded."}
          </p>
        </section>

        <Group label="What leaves this phone" footer="Nothing else. No account, no analytics, no advertising identifiers.">
          <Row icon="weather" title={`A weather forecast for ${loc.label.split(",")[0]}`} subtitle="Sent to Open-Meteo with the district’s coordinates, nothing about her." />
          <Row icon="lock" title="Cycle dates, notes, symptoms" subtitle="Never. They stay here." />
        </Group>

        <Group label="Backup" footer={`Exports ${cycles.length} recorded ${cycles.length === 1 ? "period" : "periods"} as an encrypted file. Only the dates are included: no location, no notes, no symptoms.`}>
          <div className="flex gap-3 p-5">
            <Button full variant="phase" icon="download" onClick={() => setMode("export")}>Export</Button>
            <Button full variant="secondary" icon="upload" onClick={() => setMode("restore")}>Restore</Button>
          </div>
        </Group>

        <Group label="Delete">
          <Row icon="trash" danger title="Withdraw consent and delete everything" subtitle="Removes every record, preference and reminder from this phone." onClick={() => setMode("delete")} />
        </Group>
      </div>

      <ExportSheet open={mode === "export"} onClose={() => setMode(null)} />
      <RestoreSheet open={mode === "restore"} onClose={() => setMode(null)} />
      <DeleteSheet open={mode === "delete"} onClose={() => setMode(null)} />
    </Screen>
  );
}

function ExportSheet({ open, onClose }: { open: boolean; onClose: () => void }) {
  const cycles = useStore((s) => s.cycles);
  const show = useToast((s) => s.show);
  const [pass, setPass] = useState("");
  const [busy, setBusy] = useState(false);
  return (
    <Sheet open={open} onClose={onClose} title="Export" subtitle="Choose a passphrase. Without it the file cannot be read, by anyone, including you.">
      <div className="space-y-6">
        <Field label="Passphrase" hint="At least 6 characters. It is not stored.">
          <TextInput type="password" value={pass} onChange={(e) => setPass(e.target.value)} autoComplete="new-password" />
        </Field>
        <Button
          full
          variant="phase"
          disabled={pass.length < 6 || busy || cycles.length === 0}
          onClick={async () => {
            setBusy(true);
            try {
              const blob = await exportBackup(cycles, pass);
              const a = document.createElement("a");
              a.href = URL.createObjectURL(blob);
              a.download = `elara-backup-${dateKey(new Date())}.elara`;
              a.click();
              setTimeout(() => URL.revokeObjectURL(a.href), 1000);
              show("Encrypted file saved");
              setPass("");
              onClose();
            } finally {
              setBusy(false);
            }
          }}
        >
          {busy ? "Encrypting…" : "Save encrypted file"}
        </Button>
      </div>
    </Sheet>
  );
}

function RestoreSheet({ open, onClose }: { open: boolean; onClose: () => void }) {
  const replace = useStore((s) => s.replaceCycles);
  const show = useToast((s) => s.show);
  const file = useRef<File | null>(null);
  const [name, setName] = useState("");
  const [pass, setPass] = useState("");
  const [error, setError] = useState<string | null>(null);
  return (
    <Sheet open={open} onClose={onClose} title="Restore" subtitle="Replaces the recorded period starts on this phone with the ones in the file.">
      <div className="space-y-6">
        <Field group label="Backup file">
          <label className="flex h-14 cursor-pointer items-center justify-between rounded-2xl bg-paper-2 px-4 text-[16px]">
            <span className={name ? "" : "text-ink-3"}>{name || "Choose an .elara file"}</span>
            <Icon name="upload" size={20} className="text-ink-2" />
            <input
              type="file"
              accept=".elara,application/json"
              className="sr-only"
              onChange={(e) => { file.current = e.target.files?.[0] ?? null; setName(file.current?.name ?? ""); setError(null); }}
            />
          </label>
        </Field>
        <Field label="Passphrase">
          <TextInput type="password" value={pass} onChange={(e) => { setPass(e.target.value); setError(null); }} autoComplete="current-password" />
        </Field>
        {error && <p role="alert" className="rounded-2xl bg-danger/10 px-4 py-3 text-[14.5px] text-danger">{error}</p>}
        <Button
          full
          variant="phase"
          disabled={!name || !pass}
          onClick={async () => {
            try {
              replace(await importBackup(file.current!, pass));
              show("History restored");
              setPass("");
              onClose();
            } catch (e) {
              setError(e instanceof Error ? e.message : "Could not restore that file.");
            }
          }}
        >
          Restore history
        </Button>
      </div>
    </Sheet>
  );
}

function DeleteSheet({ open, onClose }: { open: boolean; onClose: () => void }) {
  const withdraw = useStore((s) => s.withdraw);
  return (
    <Sheet open={open} onClose={onClose} title="Delete everything?" subtitle="The cycle dates, symptoms, preferences and reminders stored on this phone will be deleted. This cannot be undone.">
      <div className="space-y-3">
        <Button
          full
          variant="danger"
          onClick={() => {
            onClose();
            setTimeout(() => {
              withdraw();
              useNav.setState({ stack: [], tab: "today", log: null });
            }, 320);
          }}
        >
          Delete everything
        </Button>
        <Button full variant="ghost" onClick={onClose}>Keep them</Button>
      </div>
    </Sheet>
  );
}
