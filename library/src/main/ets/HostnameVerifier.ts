
import { SSLSession } from "./Socket/SSLSocket";

export interface HostnameVerifier {
  verify(var1: string, sslSession: SSLSession): Promise<boolean>;
}

