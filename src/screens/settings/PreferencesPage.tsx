// Preferences: two lists, kept visibly apart. What she has said carries more
// weight than what you have noticed, and Today says which one it used.

import { useState } from "react";
import { PREF_CATEGORIES, prefCategoryLabel, type PrefCategory, type Preference } from "@/domain/types";
import { useToast } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Icon } from "@/ui/Icon";
import { Button, Chip, Field, Group, Row, TextInput, Toggle } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";
import { Sheet } from "@/ui/Sheet";

type Editing = { pref?: Preference; source: "her" | "you" } | null;

export default function PreferencesPage() {
  const prefs = useStore((s) => s.preferences);
  const [editing, setEditing] = useState<Editing>(null);
  const her = prefs.filter((p) => p.source === "her");
  const you = prefs.filter((p) => p.source === "you");

  const rowFor = (p: Preference) => (
    <Row
      key={p.id}
      title={p.value}
      subtitle={
        p.source === "her"
          ? `${prefCategoryLabel(p.category)} · ${p.shared ? "Shared with you" : "Kept private"}`
          : `${prefCategoryLabel(p.category)} · ${p.confirmed ? "She confirmed" : "Unconfirmed"}`
      }
      onClick={() => setEditing({ pref: p, source: p.source })}
    />
  );

  return (
    <Screen back title="Preferences" subtitle="Two lists. What she has told you carries more weight than what you have noticed, and Today says which it used.">
      <div className="space-y-9">
        <section>
          <div className="mb-3 flex items-center gap-2.5 px-1.5">
            <Icon name="message" size={20} className="text-phase-ink" />
            <h2 className="display text-[22px] font-medium">What she has said</h2>
          </div>
          <p className="mb-4 px-1.5 text-[14.5px] leading-snug text-ink-2">
            She fills this in herself, if she wants to. Each answer can be kept private. Everything is stored on this phone, and whoever holds it can open this screen.
          </p>
          <Group>
            {her.map(rowFor)}
            <Row icon="plus" title="Add an answer she gave" onClick={() => setEditing({ source: "her" })} chevron={false} />
          </Group>
        </section>

        <section>
          <div className="mb-3 flex items-center gap-2.5 px-1.5">
            <Icon name="eye" size={20} className="text-ink-2" />
            <h2 className="display text-[22px] font-medium">What you have noticed</h2>
          </div>
          <p className="mb-4 px-1.5 text-[14.5px] leading-snug text-ink-2">
            Your own notes. They are treated as observations, not facts, and they rank below anything she has said.
          </p>
          <Group>
            {you.map(rowFor)}
            <Row icon="plus" title="Add something you noticed" onClick={() => setEditing({ source: "you" })} chevron={false} />
          </Group>
        </section>
      </div>
      <PrefEditor editing={editing} onClose={() => setEditing(null)} />
    </Screen>
  );
}

function PrefEditor({ editing, onClose }: { editing: Editing; onClose: () => void }) {
  // Remount per target so the form state resets cleanly.
  const key = editing ? (editing.pref?.id ?? `new-${editing.source}`) : "none";
  return (
    <Sheet open={!!editing} onClose={onClose} title={editing?.pref ? "Edit" : editing?.source === "her" ? "An answer she gave" : "Something you noticed"}>
      {editing && <PrefForm key={key} editing={editing} onClose={onClose} />}
    </Sheet>
  );
}

function PrefForm({ editing, onClose }: { editing: NonNullable<Editing>; onClose: () => void }) {
  const save = useStore((s) => s.savePreference);
  const remove = useStore((s) => s.removePreference);
  const restore = useStore((s) => s.restorePreference);
  const show = useToast((s) => s.show);
  const p = editing.pref;
  const her = editing.source === "her";
  const [category, setCategory] = useState<PrefCategory>(p?.category ?? "comfort");
  const [value, setValue] = useState(p?.value ?? "");
  const [flag, setFlag] = useState(her ? (p?.shared ?? true) : (p?.confirmed ?? false));

  return (
    <div className="space-y-6">
      <Field group label="About">
        <div className="flex flex-wrap gap-2">
          {PREF_CATEGORIES.map((c) => (
            <Chip key={c.key} selected={category === c.key} onClick={() => setCategory(c.key)}>{c.label}</Chip>
          ))}
        </div>
      </Field>
      <Field label="In their own words">
        <TextInput value={value} onChange={(e) => setValue(e.target.value)} placeholder={her ? "warm khichuri, not spicy" : "a short walk after Maghrib"} maxLength={90} />
      </Field>
      <div className="flex items-center justify-between gap-4 rounded-2xl bg-paper-2 p-4">
        <div>
          <div className="text-[16px] font-medium">{her ? "Happy to shape suggestions" : "She has confirmed this"}</div>
          <div className="text-[13.5px] leading-snug text-ink-2">
            {her ? "Off keeps it here without using it on Today." : "Only she can make it a fact."}
          </div>
        </div>
        <Toggle checked={flag} onChange={setFlag} label={her ? "Share" : "Confirmed"} />
      </div>
      <div className="flex gap-3">
        {p && (
          <Button
            variant="danger"
            onClick={() => {
              const gone = remove(p.id);
              onClose();
              if (gone) show("Removed", { label: "Undo", run: () => restore(gone) });
            }}
          >
            Remove
          </Button>
        )}
        <Button
          full
          variant="phase"
          disabled={!value.trim()}
          onClick={() => {
            save({
              id: p?.id, category, value: value.trim(), source: editing.source,
              confirmed: her ? true : flag, shared: her ? flag : false,
            });
            show("Saved");
            onClose();
          }}
        >
          Save
        </Button>
      </div>
    </div>
  );
}
