import { AnimatePresence, motion } from "motion/react";
import { useToast } from "@/store/nav";
import { SPRING } from "./motion";

export function Toaster() {
  const toast = useToast((s) => s.toast);
  const dismiss = useToast((s) => s.dismiss);
  return (
    <div className="pointer-events-none absolute inset-x-0 bottom-[calc(env(safe-area-inset-bottom)+112px)] z-50 flex justify-center px-6">
      <AnimatePresence>
        {toast && (
          <motion.div
            key={toast.id}
            role="status"
            initial={{ opacity: 0, y: 24, scale: 0.94 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 12, scale: 0.96 }}
            transition={SPRING}
            className="pointer-events-auto flex max-w-full items-center gap-5 rounded-full bg-ink py-3 pl-6 pr-3 text-[15px] font-medium text-on-ink shadow-lift"
          >
            <span className="truncate">{toast.message}</span>
            {toast.action ? (
              <button
                onClick={() => { toast.action!.run(); dismiss(); }}
                className="shrink-0 rounded-full bg-on-ink/15 px-4 py-1.5 text-[14px] font-semibold"
              >
                {toast.action.label}
              </button>
            ) : (
              <span className="w-3" />
            )}
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
