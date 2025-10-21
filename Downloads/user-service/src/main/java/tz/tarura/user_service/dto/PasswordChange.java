package tz.tarura.user_service.dto;

import lombok.Data;

@Data
public class PasswordChange {

    
    private String currentPassword;
    private String newPassword;

}
