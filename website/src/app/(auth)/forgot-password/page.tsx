"use client";

import { AnimatePresence, motion } from "motion/react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Field } from "@/components/ui/field";
import { useToast } from "@/components/ui/toast";
import { errorText } from "@/lib/api";
import { authApi } from "@/lib/endpoints";

/** Two steps, like the app: email → 6-digit code + new password. */
export default function ForgotPasswordPage() {
  const router = useRouter();
  const toast = useToast();
  const [step, setStep] = useState<"email" | "reset">("email");
  const [email, setEmail] = useState("");
  const [otp, setOtp] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function run(action: () => Promise<void>) {
    setError(null);
    setLoading(true);
    try {
      await action();
    } catch (err) {
      setError(errorText(err));
    } finally {
      setLoading(false);
    }
  }

  const sendCode = (e: React.FormEvent) => {
    e.preventDefault();
    run(async () => {
      await authApi.forgotPassword(email.trim());
      setStep("reset");
    });
  };

  const reset = (e: React.FormEvent) => {
    e.preventDefault();
    if (!/^\d{6}$/.test(otp)) return setError("Enter the 6-digit code from the email.");
    if (password.length < 8) return setError("Password must be at least 8 characters.");
    run(async () => {
      await authApi.resetPassword(email.trim(), otp, password);
      toast("Password updated — log in with your new password.");
      router.push("/login");
    });
  };

  return (
    <>
      <h1 className="font-display text-3xl text-fg">Reset password</h1>
      <AnimatePresence mode="wait">
        <motion.div
          key={step}
          initial={{ opacity: 0, x: 12 }}
          animate={{ opacity: 1, x: 0 }}
          exit={{ opacity: 0, x: -12 }}
          transition={{ duration: 0.25 }}
        >
          {step === "email" ? (
            <form onSubmit={sendCode} className="mt-8 space-y-4">
              <p className="text-muted">We&apos;ll email you a 6-digit code.</p>
              <Field label="Email" name="email" type="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
              {error ? <p className="text-sm text-danger">{error}</p> : null}
              <Button type="submit" full loading={loading}>
                Send code
              </Button>
            </form>
          ) : (
            <form onSubmit={reset} className="mt-8 space-y-4">
              <p className="text-muted">
                Code sent to <span className="text-fg">{email}</span>.
              </p>
              <Field
                label="6-digit code"
                name="otp"
                inputMode="numeric"
                maxLength={6}
                required
                value={otp}
                onChange={(e) => setOtp(e.target.value.replace(/\D/g, ""))}
                className="tracking-[0.4em]"
              />
              <Field
                label="New password"
                name="password"
                type="password"
                autoComplete="new-password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
              />
              {error ? <p className="text-sm text-danger">{error}</p> : null}
              <Button type="submit" full loading={loading}>
                Update password
              </Button>
            </form>
          )}
        </motion.div>
      </AnimatePresence>
      <p className="mt-8 text-center text-sm text-muted">
        <Link href="/login" className="hover:text-primary">
          Back to log in
        </Link>
      </p>
    </>
  );
}
