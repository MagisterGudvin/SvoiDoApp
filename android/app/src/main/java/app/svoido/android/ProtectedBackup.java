package app.svoido.android;

import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.PBEKeySpec;
import javax.crypto.spec.SecretKeySpec;

/** Local backups only. Version 1 fixes both the KDF cost and header lengths. */
public final class ProtectedBackup {
    private static final byte[] MAGIC = {'S','V','B','K',1};
    private static final int HEADER = MAGIC.length + 16 + 12;
    private static final int LIMIT = 16 * 1024 * 1024;

    private ProtectedBackup() {}

    public static byte[] transform(byte[] input, char[] password, boolean encrypt)
            throws GeneralSecurityException {
        if (input.length > LIMIT || password.length < 12 || password.length > 512)
            throw new GeneralSecurityException();
        byte[] header = new byte[HEADER];
        if (encrypt) {
            if (input.length > LIMIT - HEADER - 16) throw new GeneralSecurityException();
            new SecureRandom().nextBytes(header);
            System.arraycopy(MAGIC, 0, header, 0, MAGIC.length);
        } else {
            if (input.length < HEADER + 16 || !Arrays.equals(MAGIC, Arrays.copyOf(input, MAGIC.length)))
                throw new GeneralSecurityException();
            System.arraycopy(input, 0, header, 0, HEADER);
        }
        byte[] salt = Arrays.copyOfRange(header, MAGIC.length, HEADER - 12);
        PBEKeySpec spec = new PBEKeySpec(password, salt, 600000, 256);
        byte[] raw = null;
        try {
            raw = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(encrypt ? Cipher.ENCRYPT_MODE : Cipher.DECRYPT_MODE,
                    new SecretKeySpec(raw, "AES"), new GCMParameterSpec(128, header, HEADER - 12, 12));
            cipher.updateAAD(header);
            if (!encrypt) return cipher.doFinal(input, HEADER, input.length - HEADER);
            byte[] out = Arrays.copyOf(header, HEADER + cipher.getOutputSize(input.length));
            cipher.doFinal(input, 0, input.length, out, HEADER);
            return out;
        } finally {
            spec.clearPassword();
            if (raw != null) Arrays.fill(raw, (byte) 0);
        }
    }
}
