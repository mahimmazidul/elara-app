// Modal bottom sheet. Drag the handle (or header) down to dismiss; it follows
// the finger, then springs shut or back depending on distance and velocity.

import { AnimatePresence, motion, useDragControls } from "motion/react";
import { useEffect, type ReactNode } from "react";
import { createPortal } from "react-dom";
import { IconButton } from "./primitives";
import { useFrame } from "./frame";
import { SHEET } from "./motion";

export function Sheet({
  open,
  onClose,
  title,
  subtitle,
  children,
  footer,
}: {
  open: boolean;
  onClose: () => void;
  title?: string;
  subtitle?: string;
  children: ReactNode;
  footer?: ReactNode;
}) {
  const frame = useFrame();
  const controls = useDragControls();

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onClose]);

  if (!frame) return null;
  return createPortal(
    <AnimatePresence>
      {open && (
        <div className="absolute inset-0 z-40" key="sheet-root">
          <motion.div
            className="absolute inset-0 bg-[var(--scrim)]"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.3 }}
            onClick={onClose}
          />
          <motion.div
            role="dialog"
            aria-modal="true"
            aria-label={title}
            className="absolute inset-x-0 bottom-0 flex max-h-[92%] flex-col rounded-t-[34px] bg-card shadow-lift"
            initial={{ y: "100%" }}
            animate={{ y: 0 }}
            exit={{ y: "100%" }}
            transition={SHEET}
            drag="y"
            dragListener={false}
            dragControls={controls}
            dragConstraints={{ top: 0, bottom: 0 }}
            dragElastic={{ top: 0.04, bottom: 0.7 }}
            onDragEnd={(_, info) => {
              if (info.offset.y > 120 || info.velocity.y > 650) onClose();
            }}
          >
            <div onPointerDown={(e) => controls.start(e)} className="touch-none select-none px-6 pb-3 pt-3">
              <div className="mx-auto mb-4 h-[5px] w-10 rounded-full bg-ink/[0.18]" />
              {(title || subtitle) && (
                <div className="flex items-start justify-between gap-3">
                  <div className="min-w-0">
                    {title && <h2 className="display text-[28px] font-medium leading-tight">{title}</h2>}
                    {subtitle && <p className="mt-1 text-[15px] leading-snug text-ink-2">{subtitle}</p>}
                  </div>
                  <IconButton icon="close" label="Close" onClick={onClose} className="-mr-2 -mt-1 bg-paper-2" />
                </div>
              )}
            </div>
            <div className="scroll-y min-h-0 flex-1 px-6 pb-[calc(env(safe-area-inset-bottom)+28px)] pt-2">{children}</div>
            {footer && <div className="border-t border-line px-6 pb-[calc(env(safe-area-inset-bottom)+20px)] pt-4">{footer}</div>}
          </motion.div>
        </div>
      )}
    </AnimatePresence>,
    frame,
  );
}
