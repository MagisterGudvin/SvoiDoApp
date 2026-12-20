package app.svoido.experiment;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.security.GeneralSecurityException;
import java.util.Base64;
import java.util.UUID;

/** JVM integration fixture. Two devices share only a password-protected recovery file. */
public final class EnvelopeFixture {
    public static void main(String[] args) throws Exception {
        System.setProperty("svoido.experimentalJournal", "true");
        char[] pass = UUID.randomUUID().toString().toCharArray();
        try (JournalEnvelope a = JournalEnvelope.create("one");
             JournalEnvelope b = JournalEnvelope.restore("one", pass, a.recovery(pass));
             JournalEnvelope other = JournalEnvelope.create("one");
             BufferedReader reader = new BufferedReader(new InputStreamReader(System.in))) {
            java.util.Arrays.fill(pass, (char) 0);
            String line;
            while ((line = reader.readLine()) != null) {
                String[] parts = line.split(" ", 4);
                JournalEnvelope device = parts[0].equals("a") ? a : parts[0].equals("b") ? b : other;
                byte[] input = Base64.getDecoder().decode(parts[3]);
                try {
                    byte[] bytes = parts[1].equals("seal")
                            ? device.seal(parts[2], input) : device.open(parts[2], input);
                    System.out.println(Base64.getEncoder().encodeToString(bytes));
                } catch (GeneralSecurityException ex) {
                    System.out.println("invalid");
                }
            }
        }
    }
}
