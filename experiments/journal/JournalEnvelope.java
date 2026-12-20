package app.svoido.experiment;

import app.svoido.android.ProtectedBackup;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/** Offline protocol experiment. Outside all Android source sets. */
final class JournalEnvelope implements AutoCloseable {
    private static final SecureRandom RANDOM = new SecureRandom();
    private static final int MAGIC = 0x53564502; // SVE, version 2
    private static final int LIMIT = 2097152 + 256; // v1 body plus its original packet name
    private static final int HEADER = 4 + 12;
    private final byte[] scope;
    private final byte[] key = new byte[32];
    private boolean closed;

    private JournalEnvelope(byte[] scope) {
        this.scope = scope;
    }

    private static byte[] scope(String workspace) throws GeneralSecurityException {
        if (!Boolean.getBoolean("svoido.experimentalJournal") || workspace.isEmpty()) {
            throw new GeneralSecurityException();
        }
        return MessageDigest.getInstance("SHA-256").digest(
                ("SvoiDo/journal/2/" + workspace).getBytes(StandardCharsets.UTF_8));
    }

    static JournalEnvelope create(String workspace) throws GeneralSecurityException {
        JournalEnvelope envelope = new JournalEnvelope(scope(workspace));
        RANDOM.nextBytes(envelope.key);
        return envelope;
    }

    // Only the password-wrapped recovery file may leave the originating device.
    synchronized byte[] recovery(char[] password) throws GeneralSecurityException {
        if (closed) throw new GeneralSecurityException();
        byte[] raw = ByteBuffer.allocate(68).putInt(MAGIC).put(scope).put(key).array();
        try {
            return ProtectedBackup.transform(raw, password, true);
        } finally {
            Arrays.fill(raw, (byte) 0);
        }
    }

    static JournalEnvelope restore(String workspace, char[] password, byte[] recovery)
            throws GeneralSecurityException {
        byte[] expected = scope(workspace);
        if (recovery.length != 68 + 49) throw new GeneralSecurityException();
        byte[] raw = ProtectedBackup.transform(recovery, password, false);
        try {
            if (raw.length != 68 || ByteBuffer.wrap(raw).getInt() != MAGIC ||
                    !MessageDigest.isEqual(Arrays.copyOfRange(raw, 4, 36), expected)) {
                throw new GeneralSecurityException();
            }
            JournalEnvelope envelope = new JournalEnvelope(expected);
            System.arraycopy(raw, 36, envelope.key, 0, 32);
            return envelope;
        } finally {
            Arrays.fill(raw, (byte) 0);
        }
    }

    synchronized byte[] seal(String packet, byte[] journal) throws GeneralSecurityException {
        if (journal.length == 0 || journal.length > LIMIT) throw new GeneralSecurityException();
        byte[] header = new byte[HEADER];
        RANDOM.nextBytes(header);
        ByteBuffer.wrap(header).putInt(MAGIC);
        Cipher cipher = cipher(Cipher.ENCRYPT_MODE, packet, header);
        byte[] sealed = Arrays.copyOf(header, HEADER + cipher.getOutputSize(journal.length));
        cipher.doFinal(journal, 0, journal.length, sealed, HEADER);
        return sealed;
    }

    synchronized byte[] open(String packet, byte[] sealed) throws GeneralSecurityException {
        if (sealed.length <= HEADER + 16 || sealed.length > LIMIT + HEADER + 16 ||
                ByteBuffer.wrap(sealed).getInt() != MAGIC) throw new GeneralSecurityException();
        Cipher cipher = cipher(Cipher.DECRYPT_MODE, packet, Arrays.copyOf(sealed, HEADER));
        return cipher.doFinal(sealed, HEADER, sealed.length - HEADER);
    }

    private Cipher cipher(int mode, String packet, byte[] header) throws GeneralSecurityException {
        if (closed || !packet.matches("sv2-[a-f0-9]{64}\\.bin")) throw new GeneralSecurityException();
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(mode, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, header, 4, 12));
        cipher.updateAAD(header);
        cipher.updateAAD(scope);
        cipher.updateAAD(packet.getBytes(StandardCharsets.US_ASCII));
        return cipher;
    }

    @Override public synchronized void close() {
        closed = true;
        Arrays.fill(key, (byte) 0);
    }
}
