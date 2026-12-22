
package com.careerportal.app.repository;

import com.careerportal.app.model.User;
import com.careerportal.app.model.Role;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;

import java.util.Optional;
import java.util.List;
import com.careerportal.app.model.AccountStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

public interface UserRepository extends JpaRepository<User, Long> {

    Optional<User> findByEmail(String email);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select user from User user where user.email = :email")
    Optional<User> findByEmailForUpdate(@Param("email") String email);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select user from User user where user.id = :id")
    Optional<User> findByIdForUpdate(@Param("id") Long id);

    boolean existsByEmail(String email);

    boolean existsByRole(Role role);
    
    long countByRole(Role role);

    long countByRoleAndAccountStatus(Role role, AccountStatus accountStatus);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select user from User user where user.role = com.careerportal.app.model.Role.ADMIN "
            + "and (user.accountStatus = com.careerportal.app.model.AccountStatus.ACTIVE "
            + "or user.accountStatus is null) order by user.id")
    List<User> lockActiveAdmins();

    @Query("select user from User user where "
            + "(:role is null or user.role = :role) and "
            + "(:status is null or user.accountStatus = :status) and "
            + "(:search is null or :search = '' or "
            + "lower(user.name) like lower(concat('%', :search, '%')) or "
            + "lower(user.email) like lower(concat('%', :search, '%'))) ")
    Page<User> searchForAdmin(@Param("search") String search,
            @Param("role") Role role, @Param("status") AccountStatus status,
            Pageable pageable);
}
