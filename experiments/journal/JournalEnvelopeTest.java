package app.svoido.experiment;

import java.security.GeneralSecurityException;
import java.util.Arrays;

public final class JournalEnvelopeTest {
    interface Operation { void run() throws GeneralSecurityException; }

    private static void reject(Operation op) throws Exception {
        try {
            op.run();
            throw new AssertionError("Invalid input accepted");
        } catch (GeneralSecurityException expected) {
            // Expected fail-closed behaviour.
        }
    }

    public static void main(String[] args) throws Exception {
        reject(() -> JournalEnvelope.create("one"));
        System.setProperty("svoido.experimentalJournal", "true");
        char[] password = java.util.UUID.randomUUID().toString().toCharArray();
        String id = "sv2-" + "0".repeat(64) + ".bin";
        byte[] journal = "{\"version\":1,\"ops\":[]}".getBytes(java.nio.charset.StandardCharsets.UTF_8);
        try (JournalEnvelope a = JournalEnvelope.create("one")) {
            byte[] sealed = a.seal(id, journal);
            if (Arrays.equals(sealed, a.seal(id, journal))) throw new AssertionError();
            byte[] recovery = a.recovery(password);
            reject(() -> JournalEnvelope.restore("two", password, recovery));
            reject(() -> JournalEnvelope.restore("one", new char[20], recovery));
            try (JournalEnvelope b = JournalEnvelope.restore("one", password, recovery)) {
                if (!Arrays.equals(journal, b.open(id, sealed))) throw new AssertionError();
                reject(() -> b.open(id.replace('0', '1'), sealed));
                reject(() -> b.seal("sv1-a.json", journal));
                reject(() -> b.open(id, journal));
                for (int i = 0; i < sealed.length; ++i) {
                    byte[] changed = sealed.clone();
                    changed[i] ^= 1;
                    reject(() -> b.open(id, changed));
                }
            }
            recovery[50] ^= 1;
            reject(() -> JournalEnvelope.restore("one", password, recovery));
        } finally {
            Arrays.fill(password, (char) 0);
        }
        System.out.println("Journal envelope checks passed");
    }
}
