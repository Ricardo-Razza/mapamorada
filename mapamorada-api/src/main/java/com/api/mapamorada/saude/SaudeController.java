package com.api.mapamorada.saude;

import java.util.Map;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** Rota de teste: abra http://localhost:8080/api/saude para ver se a API subiu. */
@RestController
public class SaudeController {

    @GetMapping("/api/saude")
    public Map<String, String> saude() {
        return Map.of("status", "ok", "sistema", "Mapa Morada");
    }
}
